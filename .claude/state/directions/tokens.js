/* Written by tools/build-tokens.mjs from tokens.json. Change the source, not this file. */
/* global window */
window.TOKENS = {
  "$description": "FOX DROP's final direction: the one source of its values. `node tools/build-tokens.mjs` checks them and writes tokens.css and tokens.js. A role names a base value for the day (`day`) and for the night (`night`); `use` is what the reference page prints.",
  "base": {
    "orange": "#ff6e31",
    "blue": "#03428e",
    "ivory": "#fffaed",
    "white": "#ffffff",
    "black": "#0e0e0e",
    "sand-1": "#f6efe1",
    "sand-2": "#eadfc9",
    "sand-3": "#e0d2b4",
    "slate": "#5b6b8c",
    "stone": "#b8b2a6",
    "coal-1": "#1c1c1c",
    "coal-2": "#262626",
    "coal-3": "#363636",
    "peach": "#ffddbf",
    "peach-deep": "#3d2617",
    "ember": "#ffc09c",
    "ember-deep": "#46200f",
    "butter": "#ffedb0",
    "butter-deep": "#3a2e10",
    "sky": "#c9d9f6",
    "sky-deep": "#15233a",
    "green": "#1e7b3c",
    "green-light": "#5cc98a",
    "green-pale": "#e5f4ea",
    "green-deep": "#0f2a1a",
    "red": "#c4281c",
    "red-light": "#ff8088",
    "red-pale": "#fdecea",
    "red-deep": "#3a1216",
    "amber": "#9a5b00",
    "amber-light": "#f2b441",
    "amber-pale": "#fff1d0",
    "amber-deep": "#33250a"
  },
  "roles": [
    {
      "title": "الأرضيات",
      "items": {
        "canvas": {
          "day": "ivory",
          "night": "black",
          "use": "خلفية كل شاشة",
          "dayHex": "#fffaed",
          "nightHex": "#0e0e0e"
        },
        "surface": {
          "day": "white",
          "night": "coal-1",
          "use": "البطاقات والحقول والشريط السفلي والورقة",
          "dayHex": "#ffffff",
          "nightHex": "#1c1c1c"
        },
        "sunken": {
          "day": "sand-1",
          "night": "coal-2",
          "use": "مكان صورة لم تصل، ومطعم مغلق",
          "dayHex": "#f6efe1",
          "nightHex": "#262626"
        }
      }
    },
    {
      "title": "الكتابة",
      "items": {
        "text": {
          "day": "blue",
          "night": "ivory",
          "use": "كل نص أساسي وأيقونة",
          "dayHex": "#03428e",
          "nightHex": "#fffaed"
        },
        "text-2": {
          "day": "slate",
          "night": "stone",
          "use": "الوصف والتفاصيل",
          "dayHex": "#5b6b8c",
          "nightHex": "#b8b2a6"
        }
      }
    },
    {
      "title": "الفعل والاختيار",
      "items": {
        "action": {
          "day": "orange",
          "night": "orange",
          "use": "الفعل الرئيسي عند الزبون: أضف، السلة، تأكيد. وعند المطعم لما يحدث وحده إن لم يردّ: القبول، وتأكيد الاستلام. لا يُستعمل في تطبيق الكابتن ولا في لوحة الإدارة",
          "dayHex": "#ff6e31",
          "nightHex": "#ff6e31"
        },
        "on-action": {
          "day": "white",
          "night": "white",
          "use": "نص الفعل الرئيسي وأيقونته فقط",
          "dayHex": "#ffffff",
          "nightHex": "#ffffff"
        },
        "pick": {
          "day": "blue",
          "night": "ivory",
          "use": "ما اختاره المستخدم، والزر الثانوي المهم. وهو لون الفعل الرئيسي في تطبيق الكابتن ولوحة الإدارة",
          "dayHex": "#03428e",
          "nightHex": "#fffaed"
        },
        "on-pick": {
          "day": "white",
          "night": "black",
          "use": "النص فوق لون الاختيار",
          "dayHex": "#ffffff",
          "nightHex": "#0e0e0e"
        }
      }
    },
    {
      "title": "الخطوط",
      "items": {
        "line": {
          "day": "sand-3",
          "night": "coal-3",
          "use": "حد خفيف للبطاقة والبحث والزر الثانوي، عدا أزرار الكابتن",
          "dayHex": "#e0d2b4",
          "nightHex": "#363636"
        },
        "divider": {
          "day": "sand-2",
          "night": "coal-3",
          "use": "فاصل بين صفين، وأشكال التحميل",
          "dayHex": "#eadfc9",
          "nightHex": "#363636"
        },
        "outline": {
          "day": "slate",
          "night": "stone",
          "use": "حد يجب أن يُرى: الحقل، وشريط الطلب النشط، ومراحل باقية، وكل زر ثانوي في تطبيق الكابتن",
          "dayHex": "#5b6b8c",
          "nightHex": "#b8b2a6"
        }
      }
    },
    {
      "title": "أنواع المطاعم",
      "items": {
        "tint-peach": {
          "day": "peach",
          "night": "peach-deep",
          "use": "شاورما وسندويش",
          "dayHex": "#ffddbf",
          "nightHex": "#3d2617"
        },
        "tint-ember": {
          "day": "ember",
          "night": "ember-deep",
          "use": "مشاوي",
          "dayHex": "#ffc09c",
          "nightHex": "#46200f"
        },
        "tint-butter": {
          "day": "butter",
          "night": "butter-deep",
          "use": "بيتزا ومعجنات",
          "dayHex": "#ffedb0",
          "nightHex": "#3a2e10"
        },
        "tint-sky": {
          "day": "sky",
          "night": "sky-deep",
          "use": "برغر ودجاج",
          "dayHex": "#c9d9f6",
          "nightHex": "#15233a"
        }
      }
    },
    {
      "title": "الحالات",
      "rule": "اللون لا يدل على الحالة وحده: معه شكل أو كلمة، لأن لوني التنبيه والخطأ متطابقان تقريباً لمن لا يميّز الأحمر من الأخضر",
      "items": {
        "ok": {
          "day": "green",
          "night": "green-light",
          "use": "تم التسليم",
          "dayHex": "#1e7b3c",
          "nightHex": "#5cc98a"
        },
        "ok-ground": {
          "day": "green-pale",
          "night": "green-deep",
          "use": "أرضية النجاح",
          "dayHex": "#e5f4ea",
          "nightHex": "#0f2a1a"
        },
        "bad": {
          "day": "red",
          "night": "red-light",
          "use": "خطأ، وإلغاء الطلب",
          "dayHex": "#c4281c",
          "nightHex": "#ff8088"
        },
        "bad-ground": {
          "day": "red-pale",
          "night": "red-deep",
          "use": "أرضية الخطأ",
          "dayHex": "#fdecea",
          "nightHex": "#3a1216"
        },
        "warn": {
          "day": "amber",
          "night": "amber-light",
          "use": "تنبيه لا يمنع الطلب",
          "dayHex": "#9a5b00",
          "nightHex": "#f2b441"
        },
        "warn-ground": {
          "day": "amber-pale",
          "night": "amber-deep",
          "use": "أرضية التنبيه",
          "dayHex": "#fff1d0",
          "nightHex": "#33250a"
        },
        "alarm": {
          "day": "red",
          "night": "red",
          "use": "أحمر ممتلئ لما لا ينتظر: زر «طوارئ»، وشريط الوقت في البطاقة المتأخرة وحدّها، والوقت المتأخر في لوحة الإدارة",
          "dayHex": "#c4281c",
          "nightHex": "#c4281c"
        },
        "on-alarm": {
          "day": "white",
          "night": "white",
          "use": "النص والأيقونة فوق الأحمر الممتلئ",
          "dayHex": "#ffffff",
          "nightHex": "#ffffff"
        },
        "info": {
          "day": "blue",
          "night": "ivory",
          "use": "نص المعلومة: شريط الإعلان، وتنبيه بدرجة «معلومة»",
          "dayHex": "#03428e",
          "nightHex": "#fffaed"
        },
        "info-ground": {
          "day": "sky",
          "night": "sky-deep",
          "use": "أرضية المعلومة",
          "dayHex": "#c9d9f6",
          "nightHex": "#15233a"
        }
      }
    }
  ],
  "pairs": [
    {
      "text": "text",
      "on": "canvas",
      "need": 4.5,
      "what": "النص الأساسي على الخلفية",
      "day": 9.26,
      "night": 18.52
    },
    {
      "text": "text",
      "on": "surface",
      "need": 4.5,
      "what": "النص الأساسي على البطاقة",
      "day": 9.66,
      "night": 16.35
    },
    {
      "text": "text",
      "on": "tint-ember",
      "need": 4.5,
      "what": "النص على أغمق لون مطعم",
      "day": 6.1,
      "night": 13.67
    },
    {
      "text": "text",
      "on": "tint-sky",
      "need": 4.5,
      "what": "النص على لون البرغر",
      "day": 6.78,
      "night": 15.11
    },
    {
      "text": "text-2",
      "on": "canvas",
      "need": 4.5,
      "what": "النص الثانوي على الخلفية",
      "day": 5.13,
      "night": 9.15
    },
    {
      "text": "text-2",
      "on": "surface",
      "need": 4.5,
      "what": "النص الثانوي على البطاقة",
      "day": 5.34,
      "night": 8.08
    },
    {
      "text": "on-pick",
      "on": "pick",
      "need": 4.5,
      "what": "النص فوق لون الاختيار",
      "day": 9.66,
      "night": 18.52
    },
    {
      "text": "ok",
      "on": "ok-ground",
      "need": 4.5,
      "what": "نص النجاح",
      "day": 4.66,
      "night": 7.44
    },
    {
      "text": "bad",
      "on": "bad-ground",
      "need": 4.5,
      "what": "نص الخطأ",
      "day": 5,
      "night": 6.8
    },
    {
      "text": "bad",
      "on": "surface",
      "need": 4.5,
      "what": "زر إلغاء الطلب",
      "day": 5.72,
      "night": 7.05
    },
    {
      "text": "warn",
      "on": "warn-ground",
      "need": 4.5,
      "what": "نص التنبيه",
      "day": 4.84,
      "night": 8.07
    },
    {
      "text": "on-alarm",
      "on": "alarm",
      "need": 4.5,
      "what": "النص فوق الأحمر الممتلئ",
      "day": 5.72,
      "night": 5.72
    },
    {
      "text": "info",
      "on": "info-ground",
      "need": 4.5,
      "what": "نص المعلومة",
      "day": 6.78,
      "night": 15.11
    },
    {
      "text": "outline",
      "on": "surface",
      "need": 3,
      "what": "الحد الذي يجب أن يُرى",
      "day": 5.34,
      "night": 8.08
    },
    {
      "text": "line",
      "on": "surface",
      "need": 3,
      "what": "الحد الخفيف حول البطاقة والزر",
      "decor": "للزينة: النص أو الأيقونة داخله هو ما يدل على الزر",
      "day": 1.49,
      "night": 1.41
    },
    {
      "text": "alarm",
      "on": "surface",
      "need": 3,
      "what": "حد البطاقة المتأخرة",
      "decor": "لا يكفي وحده ليلاً: شريط الوقت الممتلئ والكلمة التي فيه هما ما يدل على التأخر",
      "day": 5.72,
      "night": 2.97
    },
    {
      "text": "action",
      "on": "canvas",
      "need": 3,
      "what": "نجمة التقييم",
      "decor": "لا تكفي وحدها: الرقم بجانبها دائماً",
      "day": 2.67,
      "night": 6.91
    },
    {
      "text": "on-action",
      "on": "action",
      "need": 3,
      "what": "الأبيض على البرتقالي",
      "exception": "استثناء قرّره المالك في 2026-12-23: نص قصير عريض لا يقل عن 19، وأيقونته، في الفعل الرئيسي فقط. ومنذ 2026-12-24 عند الزبون والمطعم وحدهما",
      "day": 2.79,
      "night": 2.79
    }
  ],
  "type": {
    "display": {
      "size": 36,
      "line": 48,
      "weight": 700,
      "use": "الوقت في أعلى صفحة المطعم",
      "sample": "25–35 د"
    },
    "title": {
      "size": 30,
      "line": 42,
      "weight": 700,
      "use": "حالة الطلب، وعنوان العرض",
      "sample": "المطعم يحضّر طلبك"
    },
    "heading": {
      "size": 22,
      "line": 32,
      "weight": 700,
      "use": "عنوان القسم، والورقة، واسم المطعم في صفحته",
      "sample": "الأقرب إليك"
    },
    "name": {
      "size": 19,
      "line": 28,
      "weight": 700,
      "use": "الفعل الرئيسي، واسم المطعم في البطاقة",
      "sample": "شاورما الزاوية"
    },
    "strong": {
      "size": 16,
      "line": 24,
      "weight": 700,
      "use": "اسم الوجبة، والسعر، والزر الثانوي",
      "sample": "وجبة بروستد 210 ₺"
    },
    "body": {
      "size": 16,
      "line": 24,
      "weight": 400,
      "use": "كل نص يُقرأ",
      "sample": "أرسلنا طلبك إلى شاورما الزاوية"
    },
    "label": {
      "size": 14,
      "line": 20,
      "weight": 500,
      "use": "الشارة، والتصنيف، وتسمية الأقسام، وأزرار لوحة الإدارة ونص بطاقتها. ليس في تطبيق الكابتن",
      "sample": "شاورما · سندويش"
    },
    "caption": {
      "size": 13,
      "line": 20,
      "weight": 400,
      "use": "الوصف والتفاصيل، وشارة لوحة الإدارة. لا شيء أصغر منه. ليس في تطبيق الكابتن ولا في أصناف الطلب الجديد عند المطعم: أصغر نص هناك 16",
      "sample": "مقطّعة مع ثوم ومخلل وبطاطا"
    }
  },
  "space": {
    "xs": {
      "value": 4,
      "use": "بين الأيقونة ونصها"
    },
    "sm": {
      "value": 8,
      "use": "بين عناصر المجموعة الواحدة"
    },
    "md": {
      "value": 12,
      "use": "بين بطاقتين، وبين الصورة والنص، وحشوة بطاقة لوحة الإدارة"
    },
    "lg": {
      "value": 16,
      "use": "حشوة البطاقة في التطبيقات"
    },
    "xl": {
      "value": 20,
      "use": "حافة الشاشة"
    },
    "2xl": {
      "value": 32,
      "use": "بين قسم وقسم"
    }
  },
  "radius": {
    "sm": {
      "value": 8,
      "use": "مربع التأشير، وشريط الوقت في البطاقة المتأخرة"
    },
    "md": {
      "value": 16,
      "use": "صورة الوجبة، والشعار، والحقل متعدد الأسطر، وخانة التنقل في الجهاز اللوحي، وبطاقة لوحة الإدارة"
    },
    "lg": {
      "value": 24,
      "use": "البطاقة في التطبيقات، والخريطة"
    },
    "xl": {
      "value": 32,
      "use": "بطاقة العرض، والتذكرة، والورقة"
    },
    "full": {
      "value": 999,
      "use": "الأزرار والحقول والشارات. أما البطاقة وخانة التنقل ومربع التأشير فلكل منها زاويته ولو كان يُضغط"
    }
  },
  "size": {
    "touch": {
      "value": 48,
      "use": "أصغر مساحة لمس، وكل زر عادي في التطبيقات"
    },
    "main": {
      "value": 60,
      "use": "الفعل الرئيسي، والسلة، والطلب النشط"
    },
    "step": {
      "value": 64,
      "use": "زر كل خطوة في طلب الكابتن، بعرض الشاشة"
    },
    "nav": {
      "value": 68,
      "use": "الشريط السفلي، دون حافة الهاتف"
    },
    "chip": {
      "value": 36,
      "use": "الشارة في التطبيقات، وعدد السلة"
    },
    "desk": {
      "value": 36,
      "use": "كل زر وحقل وقسم في لوحة الإدارة، لأنها تُستعمل بالفأرة"
    },
    "tag": {
      "value": 24,
      "use": "شارة لوحة الإدارة"
    },
    "tile": {
      "value": 60,
      "use": "صورة المطعم في القائمة"
    },
    "tile-lg": {
      "value": 72,
      "use": "صورة الوجبة"
    },
    "icon": {
      "value": 24,
      "use": "الأيقونة وحدها، سماكة 2"
    },
    "icon-sm": {
      "value": 18,
      "use": "الأيقونة بجانب نص، سماكة 2.4"
    }
  },
  "duration": {
    "press": {
      "value": 110,
      "use": "الانكماش لحظة اللمس"
    },
    "fade": {
      "value": 180,
      "use": "لون يتغير، وشيء يختفي"
    },
    "swap": {
      "value": 320,
      "use": "نص يحل محل نص"
    },
    "close": {
      "value": 460,
      "use": "إغلاق صفحة أو ورقة"
    }
  },
  "spring": {
    "settle": {
      "k": 280,
      "c": 22,
      "use": "رجوع الزر بعد الضغط، ووصول الرسمة إلى الطبق"
    },
    "soft": {
      "k": 260,
      "c": 24,
      "use": "ظهور السلة والطلب النشط والرسالة"
    },
    "sheet": {
      "k": 200,
      "c": 27,
      "use": "بطاقة تكبر وتصير صفحة، وورقة تصعد"
    },
    "lead": {
      "k": 620,
      "c": 36,
      "use": "الطرف الأول من مؤشر الاختيار"
    },
    "trail": {
      "k": 190,
      "c": 19,
      "use": "الطرف الثاني، يصل بعده فيتمدد المؤشر"
    }
  }
};
