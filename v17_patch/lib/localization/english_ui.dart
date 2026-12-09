// Application-owned interface copy only. Never apply to conversation content.
const englishLabels = <String, String>{
  "إبلاغ عن الرد": "Report reply",
  "البلاغ وصل": "Report received",
  "سبب البلاغ": "Reason",
  "نصيحة خطرة أو إيذاء": "Dangerous advice or harm",
  "إساءة أو كراهية": "Abuse or hate",
  "محتوى جنسي غير مناسب": "Inappropriate sexual content",
  "مشكلة خصوصية": "Privacy concern",
  "معلومة مضللة": "Misleading information",
  "سبب آخر": "Other",
  "ملاحظة — اختياري": "Note — optional",
  "من غير بيانات شخصية إضافية": "Please leave out extra personal information",
  "موافق أشارك الرد وملاحظتي للمراجعة":
      "I agree to share this reply and my note for review",
  "جاري الإرسال…": "Sending…",
  "إرسال البلاغ": "Send report",
  "تعذّر إرسال البلاغ. الرد لازم يكون محفوظ ومتزامن؛ جرّب تاني.": "Could not send the report. The reply must be saved and synced. Please try again.",
  "شكرًا لتنبيهنا. هنراجع الرد لتحسين أمان معلش. البلاغ مش خدمة طوارئ.": "Thank you. We will review the reply to improve Maalish safety. Reporting is not an emergency service.",
  "هنبعت الرد اللي اخترته وملاحظتك فقط للإدارة مع معرّف حسابك لمراجعة البلاغ. باقي المحادثة مش هيتبعت. عند إغلاق البلاغ بنحذف نصه وملاحظتك، وحذف حسابك يحذف البلاغات المرتبطة بيه.": "Only the selected reply, your note and your account ID are sent to the team to review this report. The rest of your conversation is not sent. Closing a report deletes its text and note. Deleting your account removes its reports.",
  "مساحة للكلام، بحدود واضحة": "A space to talk, with clear limits",
  "معلش رفيق فضفضة بالذكاء الاصطناعي للبالغين من ١٨ سنة. مش طبيب أو معالج، ومش جهاز طبي، ومش بيقدّم تشخيص أو علاج أو بديل للرعاية المتخصصة. الردود ممكن تخطئ؛ ارجع لمختص مؤهل لأي نصيحة أو قرار طبي.": "Maalish is an AI chat companion for adults aged 18 and over. It is not a doctor, therapist or medical device and does not provide diagnosis, treatment or a substitute for professional care. Replies can be wrong. Consult a qualified professional for medical advice or decisions.",
  "لو في خطر مباشر عليك أو على شخص تاني، تواصل فورًا مع شخص موثوق أو خدمات الطوارئ المحلية. معلش والبلاغات مش خدمات طوارئ ولا متابعة بشرية فورية.": "If you or someone else is in immediate danger, contact a trusted person or local emergency services now. Maalish and its reporting feature do not provide emergency services or immediate human monitoring.",
  "تقدر تبلغ عن أي رد من داخل الشات. الرد المُبلّغ عنه وملاحظتك فقط بيتشاركوا مع الإدارة بعد موافقتك، وباقي كلامك يفضل خاص.": "You can report a reply from inside the chat. Only the reported reply and your note are shared with the team after you agree. The rest of your conversation stays private.",
  "عمري ١٨ سنة أو أكتر وفهمت حدود الخدمة":
      "I am 18 or older and understand the limits of this service",
  "فهمت، نكمل": "I understand, continue",
  "الشخصية لسه مقفولة.": "This character is still locked.",
  "الاتصال مش متاح دلوقتي. جرّب تاني.":
      "The connection is unavailable right now. Please try again.",
  "تعذّر تنفيذ الطلب.": "Could not complete this request.",
  "الحساب اتغير. افتح الصفحة من جديد.":
      "The account changed. Open this page again.",
  "سجّل الدخول عشان تكمل.": "Sign in to continue.",
  "أنا سامعك. كمل.": "I'm listening. Keep going.",
  "تجهيز عرض الرد": "Preparing the reply",
  "الاتصال انقطع قبل اكتمال الرد. جرّب تاني.":
      "The connection ended before the reply finished. Please try again.",
  "تعذّر إكمال الرد. رسالتك محفوظة؛ جرّب تاني.":
      "Could not finish the reply. Your message is saved; please try again.",
  "معلش بيرد عليك": "Maalish is replying",
  "خدمة الرد مش متاحة دلوقتي. جرّب تاني بعد شوية.":
      "Replies are unavailable right now. Please try again shortly.",
  "طلبات كتير في وقت قصير. استنى شوية وجرّب تاني.":
      "Too many requests. Wait a little and try again.",
  "جلسة الدخول محتاجة تتجدد. جرّب تاني أو سجل الدخول من جديد.":
      "Your sign-in needs refreshing. Try again or sign in again.",
  "بنستنى رد معلش": "Waiting for Maalish",
  "بنتأكد من الدخول": "Checking sign-in",
  "الاتصال بالخدمة غير متاح في النسخة دي.":
      "The service is unavailable in this version.",
  "اكتب رسالة الأول.": "Write a message first.",
  "مقدرناش نستلم الرد. راجع الاتصال وجرّب تاني.":
      "Could not receive a reply. Check your connection and try again.",
  "الرد اتأخر. رسالتك موجودة؛ جرّب تاني من زر إعادة المحاولة.":
      "The reply took too long. Your message is saved; use Retry to try again.",
  "الاتصال اتأخر أو تعذّر": "The connection was slow or unavailable",
  "تم استلام الرد": "Reply received",
  "تجهيز الرسالة": "Preparing your message",
  "تقدر تكمّل ضبط الإشعارات من «أنا ومعلش».":
      "You can finish notification setup from Me & Maalish.",
  "اسمح بالإشعارات": "Allow notifications",
  "مش دلوقتي": "Not now",
  "اسمح بإشعارات معلش عشان توصلك رسالة عامة، مرة يوميًا بالكتير قريب من وقت فضفضتك المعتاد بالليل، ورسائل الإدارة في أي وقت. بنستخدم ساعة الاستخدام فقط لتوقيت التذكير، من غير محتوى كلامك. تقدر توقفها من الإعدادات.": "Allow Maalish notifications for a general reminder, at most once daily near your usual evening chat time, and team messages at any time. Only the hour of use is used for timing, without chat content. You can turn them off in Settings.",
  "نطمن عليك من وقت للتاني؟": "Can we check in from time to time?",
  "تعذّر تسجيل الجهاز للإشعارات.":
      "Could not register this device for notifications.",
  "اسمح بالإشعارات من إعدادات الجهاز عشان تقدر تستقبلها.":
      "Allow notifications in device settings to receive them.",
  "سجّل الدخول الأول.": "Sign in first.",
  "تسجيل الإشعارات لسه ما اكتملش. جرّب تاني مع اتصال بالإنترنت.": "Notification registration is incomplete. Try again with an internet connection.",
  "موافق وأكمل": "Agree and continue",
  "أرجع": "Go back",
  "اقرأ سياسة الخصوصية كاملة": "Read the full privacy policy",
  "تقدر تتخطّى اختيار الشعور، وتحذف حسابك وبياناته من «أنا ومعلش». الموافقة دي تخص بيانات الخدمة، والإشعارات وتقارير الأعطال ليهم اختيارات مستقلة.": "You can skip choosing a feeling and delete your account and data from Me & Maalish. This consent covers service data; notifications and crash reports have separate choices.",
  "ضمن تشغيل الخدمة، بنسجّل تصنيفات عامة للموضوع وشعورك لو اخترته قبل وبعد الفضفضة، عشان نفهم الاحتياجات ونقيّم تجربة التطبيق. السجلات مرتبطة بمعرّف حسابك للحذف وعدّ المستخدمين؛ الإدارة بتشوف أرقامًا مجمّعة من غير نصوص الرسائل أو عناوين الفضفضات. ده تصنيف تلقائي ممكن يخطئ، ومش تقييمًا طبيًا.": "To operate the service, we record broad topic categories and the feelings you optionally choose before and after a chat. This helps us understand needs and evaluate the experience. Records use your account ID for deletion and user counts. Admins see aggregate numbers without message text or chat titles. Automatic categories can be inaccurate and are not a medical assessment.",
  "معلش تطبيق تابع لشركة Increase. رسائلك بتتعالج عبر خدمات ذكاء اصطناعي خارجية لتوليد الرد، وبتتحفظ في حسابك عشان تقدر ترجع وتكمّل.": "Maalish is an Increase app. Your messages are processed by external AI services to generate replies and saved in your account so you can return and continue.",
  'موقف عبثي': 'An absurd moment',
  'التسجيل مقفول': 'Recording locked',
  'اسحب لفوق للقفل': 'Slide up to lock',
  'معلش': 'Maalish',
  'معلش.': 'Maalish.',
  'لغة التطبيق': 'App language',
  'ابدأ فضفضة': 'Start a chat',
  'مالك؟': "What's on your mind?",
  'فضفضاتي': 'My chats',
  'أنا ومعلش': 'Me & Maalish',
  'أهلًا بيك 👋': 'Welcome 👋',
  'حاسس بإيه؟': 'How are you feeling?',
  'حاسس بإيه دلوقتي؟': 'How are you feeling right now?',
  'احكي اللي مضايقك براحتك…': "Share what's on your mind…",
  'احكي…': 'Say what you need to…',
  'احكي.': 'Let it out.',
  'الدخول بحساب Google': 'Continue with Google',
  'سجل بحساب Google': 'Sign in with Google',
  'بنفتح حسابك…': 'Signing you in…',
  'مكانك الخاص للكلام براحتك.': 'Your own space to talk freely.',
  'مكانك مستنيك 🤍': 'Your space is waiting 🤍',
  'محتاج دعوة؟ ابعتلنا طلب': 'Need an invite? Send a request',
  'دعوتك لمعلش': 'Your Maalish invitation',
  'كود الدعوة': 'Invitation code',
  'دخول / مراجعة حالة الطلب': 'Enter / check request status',
  'رسالة للإدارة — اختياري': 'Message to the team — optional',
  'من غير تفاصيل شخصية أو حساسة':
      'Please leave out personal or sensitive details',
  'ابعت طلب الحصول على دعوة': 'Request an invitation',
  'طلبك وصل. تقدر تتابع حالته من هنا.':
      'Request received. Check its status here.',
  'اكتب كود الدعوة لو معاك واحد، أو ابعت طلب للإدارة من نفس حساب Google وهتقدر تتابع الرد هنا.': 'Enter your invitation code, or send the team a request using your Google account. You can check the response here.',
  'لو التسجيل بالدعوات، هتقدر تدخل الكود بعد تسجيل حسابك أو تتابع طلبك. حسابك الحالي يفضل متاح لو التسجيل الجديد اتقفل.': 'If invitations are required, enter your code after signing in or check your request. Existing admitted accounts keep access when registration closes.',
  'قبل ما نبدأ نحكي': 'Before we start talking',
  'موافق، يلا نبدأ': "I agree, let's begin",
  'بنجهّز اختياراتك…': 'Saving your choices…',
  'قرأت وفهمت بيانات الخدمة وسياسة الاستخدام':
      'I have read and understood the service information and terms',
  'اقرأ سياسة الاستخدام والخصوصية': 'Read the terms and privacy policy',
  'سياسة الاستخدام والخصوصية': 'Terms & privacy',
  'اسمح بإشعارات معلش': 'Allow Maalish notifications',
  'أشارك تقارير الأعطال': 'Share crash reports',
  'تذكير عام بليل ورسائل الإدارة؛ تقدر توقفها بعدين.': 'General evening reminders and team messages. You can turn them off later.',
  'اختياري: معلومات تقنية بدون نصوص الفضفضات أو الذكريات أو الإيميل.': 'Optional technical information, without chat text, memories or email addresses.',
  'معلش مساحة للكلام براحتك، تابع لشركة Increase. الدخول بحساب Google عشان تقدر ترجع لفضفضاتك.': 'Maalish is a space to talk freely, owned by Increase. Sign in with Google to return to your saved chats.',
  'رسائلك والصوت بيتعالجوا عبر خدمات ذكاء اصطناعي خارجية للرد عليك، وبيتحفظوا بصورة خاصة في حسابك. الفويس بيفضل رسالة صوتية، وبيُحفظ تفريغه داخليًا لفهم الكلام. حذف الفضفضة أو الحساب بيحذف تسجيلاتها كمان.': 'Your messages and audio are processed by external AI services to generate replies and saved privately in your account. Voice messages remain playable audio; their transcripts are kept internally to understand the conversation. Deleting a chat or your account also deletes its recordings.',
  'ضمن تشغيل الخدمة بنسجّل تصنيفات عامة للمواضيع، وشعورك وتقييم النهاية لو اخترتهم، ومؤشرات تقنية ومدة الاستخدام في الواجهة. الإدارة بتشوف تحليلات مجمّعة، مش نصوص كلامك. التصنيفات والتقييمات مش تشخيصًا أو قياسًا طبيًا.': 'The service records broad topic categories, optional mood and closing feedback, technical metrics and foreground use time. The team sees aggregate insights rather than your conversation text. Categories and feedback are not a diagnosis or a medical measure.',
  'الميكروفون للتسجيل فقط. اسمح به دلوقتي لو هتستخدم الفويس؛ لو رفضت تقدر تكمّل بالكتابة. الإشعارات وتقارير الأعطال اختيارات مستقلة وتقدر تغيّرهم من الإعدادات.': 'The microphone is used for recording. Allow it if you want voice messages; you can still type if you decline. Notifications and crash reports are separate choices that you can change in Settings.',
  'إعدادات التطبيق': 'App settings',
  'الإشعارات': 'Notifications',
  'تقارير الأعطال': 'Crash reports',
  'إذن الميكروفون': 'Microphone permission',
  'الإشعارات، الميكروفون والخصوصية': 'Notifications, microphone & privacy',
  'إعدادات إشعارات الجهاز': 'Device notification settings',
  'تذكير عام في المساء ورسائل الإدارة. إيقاف الاختيار يوقف النوعين.': 'General evening reminders and team messages. Turning this off stops both.',
  'غيّر السماح بالتسجيل من أذونات التطبيق.':
      'Change recording permission in your device app settings.',
  'اختياري: بيانات تقنية بدون رسائلك أو ذكرياتك أو إيميلك.':
      'Optional technical data, without your messages, memories or email.',
  'راجع إذن الإشعارات والاتصال من إعدادات الجهاز.':
      'Check notification permission and your connection in device settings.',
  'الخصوصية': 'Privacy',
  'حساب معلش': 'Maalish account',
  'مسجل الدخول': 'Signed in',
  'أنت داخل كضيف': 'Guest account',
  'اربط حساب Google عشان تقدر ترجع لذاكرتك وسجل جلساتك من أجهزة تانية.': 'Connect Google to access your memories and chat history on other devices.',
  'خروج': 'Sign out',
  'معلش يناديني': 'What should Maalish call me?',
  'اسمك أو اللقب اللي تحبه': 'Your name or preferred nickname',
  'طريقة كلام معلش': 'How Maalish talks',
  'متوازن': 'Balanced',
  'هادي': 'Calm',
  'ساخر': 'Witty',
  'صاحبي': 'Friendly',
  'عادي تهزر معايا': 'Light jokes are okay',
  'افتكر المواضيع المهمة': 'Remember important topics',
  'متدينيش نصايح إلا لما أطلب': "Only give advice when I ask",
  'احفظ الإعدادات': 'Save settings',
  'اتحفظت إعداداتك': 'Settings saved',
  'معلش فاكر عني إيه؟': 'What does Maalish remember?',
  'المعلومات دي بتساعد الشات الجديد يفهمك. تقدر تعدّلها أو تمسحها، وتقفل الذاكرة من الإعدادات.': 'These notes help new chats understand you. Edit or delete them, or turn memory off in Settings.',
  'لسه مفيش معلومات محفوظة.': 'No memories saved yet.',
  'تعديل المعلومة': 'Edit memory',
  'تعديل': 'Edit',
  'حفظ': 'Save',
  'حذف': 'Delete',
  'حذف الحساب وبياناته': 'Delete account and data',
  'حذف حسابك وبياناتك؟': 'Delete your account and data?',
  'احذف الحساب': 'Delete account',
  'هتتحذف محادثاتك وذكرياتك وتفضيلاتك من الحساب. العملية نهائية. لو مسجل بجوجل هنطلب منك تأكيد الدخول بنفس الحساب.': 'Your chats, memories and preferences will be deleted from your account. This is permanent. Google users will be asked to confirm by signing in to the same account.',
  'جاري حذف الحساب…': 'Deleting account…',
  'اختار نفس حساب Google لتأكيد الحذف.':
      'Choose the same Google account to confirm deletion.',
  'الحذف ما اكتملش. راجع الاتصال وجرّب تاني.':
      'Deletion did not complete. Check your connection and try again.',
  'تعذّر إكمال الحذف. جرّب تاني.':
      'Could not finish deleting. Please try again.',
  'محادثاتك وذاكرتك محفوظين في حسابك مع نسخة على جهازك، وبيتعالجوا عبر خدمات ذكاء اصطناعي خارجية لتوليد الرد. تقدر تحذف المحادثات أو الذكريات، وتشوف تفاصيل معالجة البيانات في السياسة الكاملة.': 'Chats and memories are saved in your account with a copy on your device, and processed by external AI services to generate replies. You can delete chats or memories and read the full policy for processing details.',
  'تطبيق معلش تابع لشركة Increase': 'Maalish is owned by Increase',
  '© 2026 Increase. جميع الحقوق محفوظة.':
      '© 2026 Increase. All rights reserved.',
  'شخصيتي': 'My character',
  'شخصيتي ومجموعتي': 'My character collection',
  'اختار كائنك': 'Choose your creature',
  'شخصيتك باختيارك. وكل كائن تفتحه بيفضل عندك.':
      'Your character, your choice. Every creature you unlock stays yours.',
  'تحديث التقدم': 'Refresh progress',
  'بنحفظ…': 'Saving…',
  'دي شخصيتي، يلا نبدأ': "That's my character. Let's go!",
  'شارك شخصيتك من معلش': 'Share your Maalish character',
  'كائنات البداية': 'Starter creatures',
  'تتفتح معاك واحدة واحدة': 'Unlock as you go',
  'مجموعتك كبرت! 🎉': 'Your collection has grown! 🎉',
  'أشوف مجموعتي': 'View my collection',
  'الشخصيات دي بقت عندك. اختار اللي يعجبك أو خليك بشخصيتك.': 'These characters are yours now. Pick one, or keep your current character.',
  'الأيام مش لازم تكون متتالية، ومفيش شخصية بتضيع منك.':
      "Days don't need to be consecutive, and unlocked characters stay yours.",
  'فتح الشخصية متوقف مؤقتًا': 'New unlocks for this character are paused',
  'متوقفة مؤقتًا': 'Temporarily paused',
  'مجموعتك والمكافآت اللي فتحتها': 'Your collection and unlocked rewards',
  'شارك معلش': 'Share Maalish',
  'كارت الشخصية باسم معلش ورابط التطبيق':
      'A character card with Maalish and the app link',
  'لمض وقلبه طيب': 'Cheeky, with a kind heart',
  'الكلام اللي جواك، ليه مكان.': "There's a space for what you need to say.",
  'خدت وقت صغير لنفسي.': 'I took a little time for myself.',
  'مش لازم أرتّب كلامي.': "I don't have to find the perfect words.",
  'بنشارك الشخصية والعبارة اللي اخترتها فقط.':
      'Only your character and chosen phrase are shared.',
  'مشاركة الستوري': 'Share story',
  'بنجهّز الستوري…': 'Preparing your story…',
  'تعذّر تجهيز الستوري. جرّب تاني.':
      'Could not prepare the story. Please try again.',
  'تعذّر حفظ الاختيار. اتأكد من الاتصال وجرّب تاني.':
      'Could not save your choice. Check your connection and try again.',
  'دعواتي': 'My invitations',
  'رصيد الدعوات والأكواد اللي شاركتها':
      'Your invitation balance and shared codes',
  'اعزم حد ياخد راحته 🤍': 'Invite someone to their own space 🤍',
  'كل دعوة شخصية لاستخدام واحد. احتفظ بالكود للشخص اللي هتعزمه. الإدارة ممكن توقف كود أو تغيّر الرصيد.': 'Each personal invite is single-use. Keep the code for the person you invite. The team can revoke codes or adjust balances.',
  'إنشاء دعوة': 'Create an invite',
  'بنجهّز الدعوة…': 'Creating your invite…',
  'أول دعوة تعملها هتظهر هنا.': 'Your first invitation will appear here.',
  'الدعوة اتوقفت': 'Invitation revoked',
  'اتستخدمت': 'Used',
  'انتهت صلاحيتها': 'Expired',
  'متاحة': 'Available',
  'نسخ': 'Copy',
  'مشاركة': 'Share',
  'افتح أي فضفضة وكمّل من آخر نقطة. كلامك بيتحفظ تلقائيًا.': 'Open a chat and pick up where you left off. Your conversation saves automatically.',
  'أول فضفضة هتبدأها هتلاقيها هنا.': 'Your first chat will appear here.',
  'حذف الفضفضة؟': 'Delete this chat?',
  'حذف الفضفضة': 'Delete chat',
  'هتتمسح رسائلها من الجهاز والحساب عند الاتصال. المعلومات المحفوظة في الذاكرة تقدر تمسحها من «أنا ومعلش».': 'Its messages will be deleted from this device and your account when connected. Delete separately saved memories from Me & Maalish.',
  'بتشوف النسخة المحفوظة على الجهاز. اسحب لتحديث المزامنة.':
      'Showing the copy saved on this device. Pull to sync.',
  'ملخصات النسخ السابقة': 'Earlier-version summaries',
  'النسخ القديمة حفظت ملخصات فقط؛ الرسائل الكاملة مش متاحة للاسترجاع.': 'Earlier versions saved summaries only; their complete messages cannot be recovered.',
  'ابدأ محادثة من الملخص': 'Start a chat from this summary',
  'حذف الملخص': 'Delete summary',
  'الرسائل الصوتية': 'Voice messages',
  'رسالة صوتية': 'Voice message',
  'إرسال الفويس': 'Send voice message',
  'تشغيل أو إيقاف الفويس': 'Play or pause voice message',
  'إيقاف ومعاينة': 'Stop and preview',
  'بحفظ…': 'Saving…',
  'اضغط باستمرار للتسجيل، اترك للإرسال، اسحب لأعلى للقفل':
      'Hold to record, release to send, slide up to lock',
  'اسحب لفوق أثناء التسجيل للقفل · الحد الأقصى دقيقة ونصف':
      'Slide up to lock · maximum 90 seconds',
  'هنستخدم الميكروفون لما تبدأ التسجيل. الفويس بيتحفظ في حسابك، وبيتبعث لخدمة ذكاء اصطناعي لفهمه والرد عليه. تفريغ الصوت بيُحفظ داخليًا ضمن المحادثة، لكن اللي هيظهر لك رسالة صوتية. حذف الفضفضة أو الحساب بيحذف تسجيلاتها كمان.': 'The microphone is used when you record. Audio is saved privately in your account and sent to an AI service to understand and answer. Transcripts are kept internally, while your chat shows playable audio. Deleting a chat or account also deletes its recordings.',
  'اسمح بالميكروفون من إعدادات التطبيق عشان تسجّل.':
      'Allow microphone access in app settings to record.',
  'التسجيل محفوظ هنا. جرّب الإرسال تاني.':
      'Your recording is saved here. Try sending again.',
  'التسجيل مش متاح؛ جرّب تاني.':
      'The recording is unavailable. Please try again.',
  'تعذّر بدء التسجيل. اتأكد من إذن الميكروفون وجرّب تاني.':
      'Could not start recording. Check microphone permission and try again.',
  'تعذّر إيقاف التسجيل؛ جرّب تسجيله من جديد.':
      'Could not stop the recording. Please record it again.',
  'بفهم رسالتك الصوتية…': 'Understanding your voice message…',
  'معلش بيرد…': 'Maalish is replying…',
  'سامع صوتك 🎙️': 'Listening to your voice 🎙️',
  'سامعك 👂': "I'm listening 👂",
  'معاك بجدية 🤍': "I'm here with you 🤍",
  'معلش جنبك': 'Maalish is here for you',
  'معلش سامعك': 'Maalish is listening',
  'في رسالة محفوظة لسه ما جالهاش رد. اضغط إعادة المحاولة لما تكون جاهز.':
      'A saved message still needs a reply. Tap Retry when you are ready.',
  'إعادة المحاولة': 'Retry',
  'إعادة الحفظ': 'Save again',
  'الرد ظاهر، لكن حفظه تعذّر. اضغط إعادة الحفظ.':
      'Your reply is visible, but saving failed. Tap Save again.',
  'تعذّر استلام الرد. جرّب تاني.':
      'Could not receive a reply. Please try again.',
  'تعذّر حفظ الرسالة على الجهاز؛ جرّب الحفظ تاني.':
      'Could not save the message on this device. Please try again.',
  'تعذّر الحفظ. جرّب تاني.': 'Could not save. Please try again.',
  'تعذّر الحفظ. ارجع للمحادثة وحاول تاني.':
      'Could not save. Return to the chat and try again.',
  'مقدرناش نفتح الفضفضة. ارجع وجرّب تاني.':
      'Could not open this chat. Go back and try again.',
  'الفضفضة محفوظة على الجهاز. اتصل بالإنترنت واضغط إعادة المحاولة لإرسال الفويس.': 'Your chat is saved on this device. Connect to the internet and tap Retry to send your voice message.',
  'محفوظة على الجهاز · في انتظار المزامنة': 'Saved on device · waiting to sync',
  'خلّي الرسالة أقل من ٥٠٠٠ حرف وقسّم الكلام على رسايل.': 'Keep each message under 5,000 characters. You can split it into several messages.',
  'لو في خطر مباشر عليك أو على شخص تاني، تواصل فورًا مع شخص موثوق أو خدمات الطوارئ المحلية.': 'If you or someone else is in immediate danger, contact a trusted person or local emergency services now.',
  'اختياري، ومفيش إجابة صح أو غلط.':
      'Optional. There is no right or wrong answer.',
  'أتخطى اختيار الشعور': 'Skip choosing a feeling',
  'يلا نحكي': "Let's talk",
  'اسمعني بس': 'Just listen',
  'ساعدني أفكر': 'Help me think',
  'خلينا نهزر عليها': 'A little humour might help',
  'قولّي رأيك': 'Tell me what you think',
  'خلاص كده': "That's enough for now",
  'وفي الآخر…': 'And now…',
  'يمكن المشكلة لسه موجودة…': 'The problem may still be there…',
  'بس على الأقل طلعت اللي جواك.': 'But you gave yourself some space to talk.',
  'بقيت عامل إيه؟': 'How do you feel now?',
  'إنهاء من غير تقييم': 'Finish without feedback',
  'مش هقاطعك.': "I won't interrupt.",
  'مش لازم ترتب كلامك.\nقول اللي جواك زي ما هو.':
      "You don't need the perfect words.\nSay it as it comes.",
  'مش كل حاجة ليها حل دلوقتي.\nبس ساعات إن حد يسمعك بيفرق.': "Not everything needs a solution right now.\nSometimes being heard makes a difference.",
  'اكتب أو اتكلم براحتك.\nمفيش حكم ومفيش استعجال.':
      'Type or speak freely.\nNo judgement and no rush.',
  'معلش — مساحة للكلام براحتك': 'Maalish — a space to talk freely',
  'التالي': 'Next',
  'يلا نبدأ': "Let's begin",
  'تمام': 'Okay',
  'موافق': 'I agree',
  'رجوع': 'Back',
  'إلغاء': 'Cancel',
  'مقدرناش نكمل الدخول بحساب Google. جرّب تاني.':
      'Could not complete Google sign-in. Please try again.',
  'تعذّر فتح الحساب. جرّب تاني.':
      'Could not open your account. Please try again.',
  'متنرفز': 'Angry',
  'زعلان': 'Sad',
  'قلقان': 'Anxious',
  'مخذول': 'Let down',
  'تايه': 'Lost',
  'حاجة تانية': 'Something else',
  '🙂 عادي': '🙂 Okay',
  '😤 متنرفز': '😤 Angry',
  '😔 زعلان': '😔 Sad',
  '😟 قلقان': '😟 Anxious',
  '😣 مضغوط': '😣 Stressed',
  '🫂 حاسس بوحدة': '🫂 Lonely',
  '😣 زي ما أنا': '😣 About the same',
  '😐 أخف شوية': '😐 A little lighter',
  '🙂 أحسن': '🙂 Better',
  '😌 تمام': '😌 Good',
  'قيد المراجعة': 'Under review',
  'اتقبل، اضغط مراجعة الحالة للدخول': 'Approved. Check status to enter.',
  'مقدرناش نوفر دعوة دلوقتي': 'No invitation is available right now.',
  'زومبو': 'Zoombo',
  'فِزّو': 'Fizzo',
  'كركوش': 'Karkoush',
  'نِبّو': 'Nibbo',
  'بلبوز': 'Balbooz',
  'زِغزو': 'Zigzo',
  'فرفوش': 'Farfoush',
  'كوزمو': 'Kozmo',
  'طِقطِق': 'Tiktik',
  'بومبا': 'Boomba',
  'شوشوكس': 'Shoshox',
  'لولِكس': 'Lolex',
  'ودّان وبس': 'All Ears',
  'دراما بطريق': 'Drama Penguin',
  'رغّاي المجرة': 'Galaxy Chatterbox',
  'دماغه شغّالة': 'Deep Thinker',
  'فاصل وهكمل': 'Back in a Bit',
  'رايق بالعافية': 'Barely Chilling',
  'جيلي بيحكي': 'Jelly Talks',
  'سهرانوس': 'Sahranos',
  'على مهلو': 'Easy Does It',
  'حكّاء الكواكب': 'Planet Storyteller',
  'تنّين الحكاوي': 'Story Dragon',
  'كبير الكائنات': 'Creature Chief',
};

String englishUi(String value) {
  final recording = RegExp(r'^ (\d+) ث · (.*)$').firstMatch(value);
  if (recording != null)
    return ' ${recording[1]} s · ${recording[2] == 'التسجيل مقفول' ? 'Recording locked' : 'Slide up to lock'}';
  final exact = englishLabels[value];
  if (exact != null) return exact;
  var match = RegExp(r'^إنهاء (\d+) فضفضة$').firstMatch(value);
  if (match != null)
    return 'Complete ${match[1]} ${match[1] == '1' ? 'chat' : 'chats'}';
  match = RegExp(r'^استخدام معلش في (\d+) يوم مختلف$').firstMatch(value);
  if (match != null)
    return 'Use Maalish on ${match[1]} different ${match[1] == '1' ? 'day' : 'days'}';
  match = RegExp(r'^تكملة فضفضات قديمة في (\d+) يوم مختلف$').firstMatch(value);
  if (match != null)
    return 'Continue saved chats on ${match[1]} different ${match[1] == '1' ? 'day' : 'days'}';
  if (value.startsWith('رصيد الدعوات الجديدة: '))
    return value.replaceFirst(
      'رصيد الدعوات الجديدة: ',
      'Invitations available: ',
    );
  if (value.startsWith('حالة طلبك: '))
    return 'Request status: ${englishUi(value.substring('حالة طلبك: '.length))}';
  if (value.startsWith('شخصية '))
    return 'Character: ${englishUi(value.substring(6))}';
  if (value.contains('، مقفولة، ')) {
    final parts = value.split('، مقفولة، ');
    return '${englishUi(parts[0])}, locked, ${englishUi(parts[1])}';
  }
  if (value.startsWith('دعوة ليك لمعلش 🤍'))
    return value
        .replaceFirst('دعوة ليك لمعلش 🤍', 'An invitation to Maalish 🤍')
        .replaceFirst('كودك:', 'Your code:');
  if (value.startsWith('معلش — مكانك الخاص للكلام براحتك 🤍'))
    return value.replaceFirst(
      'معلش — مكانك الخاص للكلام براحتك 🤍',
      'Maalish — your own space to talk freely 🤍',
    );
  // Emoji/label pairs are assembled by the mood selector at runtime.
  var result = value;
  for (final key in [
    'متنرفز',
    'زعلان',
    'قلقان',
    'مخذول',
    'تايه',
    'حاجة تانية',
    'موقف عبثي',
  ]) {
    result = result.replaceAll(key, englishLabels[key]!);
  }
  return result;
}
