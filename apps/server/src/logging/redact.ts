// Architecture §16: logs never contain codes, tokens, full phone numbers or a
// customer's delivery point.
// Redaction runs on the finished JSON line, after pino's serializers, so it
// covers fields, child bindings, errors and messages alike.

// A field is secret when its normalised name ends with one of these.
const SECRET_SUFFIXES = [
  'apikey',
  'authorization',
  'code',
  'codes',
  'cookie',
  'otp',
  // An otpauth:// URI carries the TOTP secret.
  'otpauthuri',
  // A failed query's values: a customer's delivery point, a name, an address.
  'params',
  'passwd',
  'password',
  'pin',
  'privatekey',
  'secret',
  'secrets',
  'token',
  'tokens',
  'totp',
];

// Fields that end like a secret but are not one.
const NOT_SECRET = new Set(['countrycode', 'currencycode', 'errorcode', 'statuscode']);

const PHONE_SUFFIXES = ['mobile', 'msisdn', 'phone', 'phonenumber', 'phones'];

const PHONE_PATTERNS = [
  // WhatsApp ids, as the otp-sender's library logs them, with or without the
  // account's device (`:3`).
  /(?<!\d)\d{8,15}(?::\d+)?@s\.whatsapp\.net/g,
  // A field that is only a WhatsApp session's address: the number, then the
  // device (`.0`). Inside a text it could be any decimal number.
  /^\d{8,15}(?:_\d+)?\.\d{1,3}$/g,
  // International, with + or 00, digit groups optionally split by spaces or dashes.
  /(?:\+|(?<!\d)00)\d(?:[\s-]?\d){7,14}(?!\d)/g,
  // Syrian numbers without a prefix: 963XXXXXXXXX and 09XXXXXXXX.
  /(?<!\d)963(?:[\s-]?\d){9}(?!\d)/g,
  /(?<!\d)09\d(?:[\s-]?\d){7}(?!\d)/g,
];

// Drizzle ends a failed query's message with the query's values, which may
// hold line breaks: everything up to the first line of the stack, by its exact
// indent, since a value may hold « at » on a line of its own.
const QUERY_VALUES = /(Failed query: [^]*?\nparams: )[^]*?(?=\n {4}at |$)/g;

// Error codes such as ECONNREFUSED or FST_ERR_VALIDATION stay readable.
const ERROR_CODE = /^[A-Z][A-Z0-9_]*$/;

export const REDACTED = '[REDACTED]';

function normalKey(key: string): string {
  return key.toLowerCase().replace(/[-_\s]/g, '');
}

function endsWithAny(key: string, suffixes: string[]): boolean {
  return suffixes.some((suffix) => key.endsWith(suffix));
}

export function maskPhone(phone: string): string {
  return `***${phone.replace(/\D/g, '').slice(-2)}`;
}

export function redactText(text: string): string {
  return PHONE_PATTERNS.reduce(
    (result, pattern) => result.replace(pattern, maskPhone),
    text.replace(QUERY_VALUES, `$1${REDACTED}`),
  );
}

// `value` is parsed JSON, so it holds no cycles and no class instances.
export function redact(value: unknown, key?: string, inError = false): unknown {
  if (key !== undefined) {
    const normal = normalKey(key);
    const keepErrorCode =
      inError && normal === 'code' && typeof value === 'string' && ERROR_CODE.test(value);
    if (endsWithAny(normal, SECRET_SUFFIXES) && !NOT_SECRET.has(normal) && !keepErrorCode) {
      return REDACTED;
    }
    if (
      endsWithAny(normal, PHONE_SUFFIXES) &&
      (typeof value === 'string' || typeof value === 'number')
    ) {
      return maskPhone(String(value));
    }
  }
  if (typeof value === 'string') return redactText(value);
  if (Array.isArray(value)) return value.map((item) => redact(item, undefined, inError));
  if (typeof value === 'object' && value !== null) {
    return Object.fromEntries(
      Object.entries(value).map(([k, v]) => [k, redact(v, k, inError || k === 'err')]),
    );
  }
  return value;
}

// Redacts one line as pino writes it.
export function redactLine(line: string): string {
  try {
    return `${JSON.stringify(redact(JSON.parse(line)))}\n`;
  } catch {
    return redactText(line);
  }
}
