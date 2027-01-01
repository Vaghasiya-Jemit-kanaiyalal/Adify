/// Supported UI languages for PosterMint MVP.
enum AppLanguage {
  en('en', 'English'),
  hi('hi', 'हिन्दी'),
  gu('gu', 'ગુજરાતી');

  const AppLanguage(this.code, this.nativeLabel);
  final String code;
  final String nativeLabel;

  static AppLanguage fromCode(String code) {
    for (final AppLanguage lang in AppLanguage.values) {
      if (lang.code == code) {
        return lang;
      }
    }
    return AppLanguage.en;
  }
}

/// Lightweight compile-time localized strings for EN, HI, and GU.
class AppStrings {
  const AppStrings(this.language);

  final AppLanguage language;

  String get appName => 'GO Poster';

  String get navHome => switch (language) {
        AppLanguage.en => 'Home',
        AppLanguage.hi => 'होम',
        AppLanguage.gu => 'હોમ',
      };

  String get navTemplates => switch (language) {
        AppLanguage.en => 'Templates',
        AppLanguage.hi => 'टेम्पलेट्स',
        AppLanguage.gu => 'ટેમ્પ્લેટ્સ',
      };

  String get navDesigns => switch (language) {
        AppLanguage.en => 'My designs',
        AppLanguage.hi => 'मेरे डिज़ाइन',
        AppLanguage.gu => 'મારી ડિઝાઇન',
      };

  String get navProfile => switch (language) {
        AppLanguage.en => 'Profile',
        AppLanguage.hi => 'प्रोफ़ाइल',
        AppLanguage.gu => 'પ્રોફાઇલ',
      };

  String get homeHeroTitle => switch (language) {
        AppLanguage.en => 'Create fast-food posters in minutes',
        AppLanguage.hi => 'मिनटों में फ़ास्ट-फ़ूड पोस्टर बनाएं',
        AppLanguage.gu => 'મિનિટોમાં ફાસ્ટ-ફૂડ પોસ્ટર બનાવો',
      };

  String get homeHeroSubtitle => switch (language) {
        AppLanguage.en => 'Pick a ready template, add your shop details, and save offline.',
        AppLanguage.hi => 'तैयार टेम्पलेट चुनें, दुकान की जानकारी जोड़ें और ऑफ़लाइन सेव करें।',
        AppLanguage.gu => 'તૈયાર ટેમ્પ્લેટ પસંદ કરો, દુકાનની માહિતી ઉમેરો અને ઓફલાઇન સેવ કરો.',
      };

  String get heroLine1 => switch (language) {
        AppLanguage.en => 'CREATE',
        AppLanguage.hi => 'बनाएं',
        AppLanguage.gu => 'બનાવો',
      };

  String get heroHighlight => switch (language) {
        AppLanguage.en => 'FAST-FOOD',
        AppLanguage.hi => 'फ़ास्ट-फ़ूड',
        AppLanguage.gu => 'ફાસ્ટ-ફૂડ',
      };

  String get heroLine3 => switch (language) {
        AppLanguage.en => 'POSTERS IN MINUTES',
        AppLanguage.hi => 'पोस्टर मिनटों में',
        AppLanguage.gu => 'પોસ્ટર મિનિટોમાં',
      };

  String get heroBullet1 => switch (language) {
        AppLanguage.en => 'Pick a ready template',
        AppLanguage.hi => 'तैयार टेम्पलेट चुनें',
        AppLanguage.gu => 'તૈયાર ટેમ્પ્લેટ પસંદ કરો',
      };

  String get heroBullet2 => switch (language) {
        AppLanguage.en => 'Add your shop details',
        AppLanguage.hi => 'दुकान की जानकारी जोड़ें',
        AppLanguage.gu => 'દુકાનની માહિતી ઉમેરો',
      };

  String get heroBullet3 => switch (language) {
        AppLanguage.en => 'Save offline',
        AppLanguage.hi => 'ऑफ़लाइन सेव करें',
        AppLanguage.gu => 'ઓફલાઇન સેવ કરો',
      };

  String get noDesignsTitle => switch (language) {
        AppLanguage.en => 'No designs yet',
        AppLanguage.hi => 'अभी कोई डिज़ाइन नहीं',
        AppLanguage.gu => 'હજુ કોઈ ડિઝાઇન નથી',
      };

  String stepsCompleted(int done) => switch (language) {
        AppLanguage.en => '$done / 3 Steps Completed',
        AppLanguage.hi => '$done / 3 चरण पूरे',
        AppLanguage.gu => '$done / 3 પગલાં પૂર્ણ',
      };

  String get browseTemplates => switch (language) {
        AppLanguage.en => 'Browse templates',
        AppLanguage.hi => 'टेम्पलेट देखें',
        AppLanguage.gu => 'ટેમ્પ્લેટ જુઓ',
      };

  String get quickEdit => switch (language) {
        AppLanguage.en => 'Quick edit',
        AppLanguage.hi => 'तुरंत एडिट',
        AppLanguage.gu => 'ઝડપી એડિટ',
      };

  String get createByFormat => switch (language) {
        AppLanguage.en => 'Create by format',
        AppLanguage.hi => 'फ़ॉर्मेट चुनें',
        AppLanguage.gu => 'ફોર્મેટ પસંદ કરો',
      };

  String get starterTemplates => switch (language) {
        AppLanguage.en => 'Starter templates',
        AppLanguage.hi => 'स्टार्टर टेम्पलेट',
        AppLanguage.gu => 'સ્ટાર્ટર ટેમ્પ્લેટ',
      };

  String get seeAll => switch (language) {
        AppLanguage.en => 'See all',
        AppLanguage.hi => 'सभी देखें',
        AppLanguage.gu => 'બધા જુઓ',
      };

  String get quickStartTitle => switch (language) {
        AppLanguage.en => '3-step print workflow',
        AppLanguage.hi => '3 आसान चरण',
        AppLanguage.gu => '3 સરળ પગલાં',
      };

  String get stepShopTitle => switch (language) {
        AppLanguage.en => 'Add your shop details',
        AppLanguage.hi => 'दुकान की जानकारी जोड़ें',
        AppLanguage.gu => 'દુકાનની માહિતી ઉમેરો',
      };

  String get stepShopSubtitle => switch (language) {
        AppLanguage.en => 'Auto-fills name, phone & address across templates',
        AppLanguage.hi => 'सभी टेम्पलेट में नाम, फ़ोन और पता अपने-आप भरेगा',
        AppLanguage.gu => 'બધા ટેમ્પ્લેટમાં નામ, ફોન અને સરનામું આપમેળે ભરાશે',
      };

  String get stepEditTitle => switch (language) {
        AppLanguage.en => 'Customize colors, text & photo',
        AppLanguage.hi => 'रंग, टेक्स्ट और फ़ोटो बदलें',
        AppLanguage.gu => 'રંગ, ટેક્સ્ટ અને ફોટો બદલો',
      };

  String get stepEditSubtitle => switch (language) {
        AppLanguage.en => 'Undo/redo safely with EN, HI & GU shaping',
        AppLanguage.hi => 'हिंदी, गुजराती और अंग्रेज़ी में सही रेंडरिंग',
        AppLanguage.gu => 'હિન્દી, ગુજરાતી અને અંગ્રેજીમાં સચોટ રેન્ડરિંગ',
      };

  String get stepExportTitle => switch (language) {
        AppLanguage.en => 'Export 300 DPI PNG or PDF',
        AppLanguage.hi => '300 DPI PNG या PDF एक्सपोर्ट करें',
        AppLanguage.gu => '300 DPI PNG અથવા PDF એક્સપોર્ટ કરો',
      };

  String get stepExportSubtitle => switch (language) {
        AppLanguage.en => 'Ready for WhatsApp status or local print shops',
        AppLanguage.hi => 'व्हाट्सएप और प्रिंट दुकान के लिए तैयार',
        AppLanguage.gu => 'વોટ્સએપ અને પ્રિન્ટ શોપ માટે તૈયાર',
      };

  String get formatCard => switch (language) {
        AppLanguage.en => 'Visiting Card',
        AppLanguage.hi => 'विज़िटिंग कार्ड',
        AppLanguage.gu => 'વિઝિટિંગ કાર્ડ',
      };

  String get formatPoster => switch (language) {
        AppLanguage.en => 'A4 Poster',
        AppLanguage.hi => 'A4 पोस्टर',
        AppLanguage.gu => 'A4 પોસ્ટર',
      };

  String get formatStory => switch (language) {
        AppLanguage.en => 'WA Story',
        AppLanguage.hi => 'WA स्टोरी',
        AppLanguage.gu => 'WA સ્ટોરી',
      };

  String get formatMenu => switch (language) {
        AppLanguage.en => 'Menu Card',
        AppLanguage.hi => 'मेनू कार्ड',
        AppLanguage.gu => 'મેનૂ કાર્ડ',
      };

  String get formatSquare => switch (language) {
        AppLanguage.en => 'Square Post',
        AppLanguage.hi => 'स्क्वायर पोस्ट',
        AppLanguage.gu => 'સ્ક્વેર પોસ્ટ',
      };

  String get proBannerTitle => switch (language) {
        AppLanguage.en => 'Upgrade to GO Poster Pro',
        AppLanguage.hi => 'GO Poster Pro लें',
        AppLanguage.gu => 'GO Poster Pro લો',
      };

  String get proBannerSubtitle => switch (language) {
        AppLanguage.en => 'Watermark-free 300 DPI exports & premium templates',
        AppLanguage.hi => 'बिना वॉटरमार्क 300 DPI एक्सपोर्ट और प्रीमियम टेम्पलेट',
        AppLanguage.gu => 'વોટરમાર્ક વગર 300 DPI એક્સપોર્ટ અને પ્રીમિયમ ટેમ્પ્લેટ',
      };

  String get recentDesigns => switch (language) {
        AppLanguage.en => 'Recent designs',
        AppLanguage.hi => 'हाल के डिज़ाइन',
        AppLanguage.gu => 'તાજેતરની ડિઝાઇન',
      };

  String get noDesignsYet => switch (language) {
        AppLanguage.en => 'No designs yet. Pick a template to create your first one.',
        AppLanguage.hi => 'अभी कोई डिज़ाइन नहीं है। पहला बनाने के लिए टेम्पलेट चुनें।',
        AppLanguage.gu => 'હજુ સુધી કોઈ ડિઝાઇન નથી. પહેલી બનાવવા ટેમ્પ્લેટ પસંદ કરો.',
      };

  String get filterAll => switch (language) {
        AppLanguage.en => 'All',
        AppLanguage.hi => 'सभी',
        AppLanguage.gu => 'બધા',
      };

  String get useTemplate => switch (language) {
        AppLanguage.en => 'Use template',
        AppLanguage.hi => 'टेम्पलेट उपयोग करें',
        AppLanguage.gu => 'ટેમ્પ્લેટ વાપરો',
      };

  String get saveDesign => switch (language) {
        AppLanguage.en => 'Save design',
        AppLanguage.hi => 'डिज़ाइन सेव करें',
        AppLanguage.gu => 'ડિઝાઇન સેવ કરો',
      };

  String get savedMessage => switch (language) {
        AppLanguage.en => 'Saved offline on this device.',
        AppLanguage.hi => 'इस डिवाइस पर ऑफ़लाइन सेव हो गया।',
        AppLanguage.gu => 'આ ડિવાઇસ પર ઓફલાઇન સેવ થયું.',
      };

  String get deleteLabel => switch (language) {
        AppLanguage.en => 'Delete',
        AppLanguage.hi => 'हटाएं',
        AppLanguage.gu => 'કાઢી નાખો',
      };

  String get businessDetails => switch (language) {
        AppLanguage.en => 'Business details',
        AppLanguage.hi => 'दुकान की जानकारी',
        AppLanguage.gu => 'દુકાનની માહિતી',
      };

  String get shopNameLabel => switch (language) {
        AppLanguage.en => 'Shop name',
        AppLanguage.hi => 'दुकान का नाम',
        AppLanguage.gu => 'દુકાનનું નામ',
      };

  String get taglineLabel => switch (language) {
        AppLanguage.en => 'Tagline',
        AppLanguage.hi => 'टैगलाइन',
        AppLanguage.gu => 'ટેગલાઇન',
      };

  String get phoneLabel => switch (language) {
        AppLanguage.en => 'Shop phone',
        AppLanguage.hi => 'दुकान फ़ोन',
        AppLanguage.gu => 'દુકાન ફોન',
      };

  String get addressLabel => switch (language) {
        AppLanguage.en => 'Address',
        AppLanguage.hi => 'पता',
        AppLanguage.gu => 'સરનામું',
      };

  String get languageLabel => switch (language) {
        AppLanguage.en => 'Language',
        AppLanguage.hi => 'भाषा',
        AppLanguage.gu => 'ભાષા',
      };

  String get saveProfile => switch (language) {
        AppLanguage.en => 'Save profile',
        AppLanguage.hi => 'प्रोफ़ाइल सेव करें',
        AppLanguage.gu => 'પ્રોફાઇલ સેવ કરો',
      };

  String get privacyConsentTitle => switch (language) {
        AppLanguage.en => 'Privacy & DPDP Consent',
        AppLanguage.hi => 'गोपनीयता और DPDP सहमति',
        AppLanguage.gu => 'ગોપનીયતા અને DPDP સંમતિ',
      };

  String get privacyConsentBody => switch (language) {
        AppLanguage.en =>
          'GO Poster stores only the shop details and designs you choose to save. You can withdraw consent or delete your account anytime.',
        AppLanguage.hi =>
          'GO Poster केवल वही दुकान जानकारी और डिज़ाइन सेव करता है जिन्हें आप चुनते हैं। आप कभी भी सहमति वापस ले सकते हैं या खाता हटा सकते हैं।',
        AppLanguage.gu =>
          'GO Poster ફક્ત તમે પસંદ કરેલી દુકાનની માહિતી અને ડિઝાઇન જ સેવ કરે છે. તમે ગમે ત્યારે સંમતિ પાછી ખેંચી શકો છો અથવા એકાઉન્ટ કાઢી શકો છો.',
      };

  String get acceptConsent => switch (language) {
        AppLanguage.en => 'I agree',
        AppLanguage.hi => 'मैं सहमत हूँ',
        AppLanguage.gu => 'હું સંમત છું',
      };

  String get withdrawConsent => switch (language) {
        AppLanguage.en => 'Withdraw consent',
        AppLanguage.hi => 'सहमति वापस लें',
        AppLanguage.gu => 'સંમતિ પાછી ખેંચો',
      };

  String get consentAccepted => switch (language) {
        AppLanguage.en => 'Consent active',
        AppLanguage.hi => 'सहमति सक्रिय',
        AppLanguage.gu => 'સંમતિ સક્રિય',
      };

  String get consentPending => switch (language) {
        AppLanguage.en => 'Consent needed',
        AppLanguage.hi => 'सहमति आवश्यक',
        AppLanguage.gu => 'સંમતિ જરૂરી',
      };

  String get signOutWipe => switch (language) {
        AppLanguage.en => 'Sign out & wipe local data',
        AppLanguage.hi => 'साइन आउट और लोकल डेटा मिटाएं',
        AppLanguage.gu => 'સાઇન આઉટ અને લોકલ ડેટા સાફ કરો',
      };

  String get wipeConfirmTitle => switch (language) {
        AppLanguage.en => 'Clear this device?',
        AppLanguage.hi => 'इस डिवाइस का डेटा मिटाएं?',
        AppLanguage.gu => 'આ ડિવાઇસનો ડેટા સાફ કરીએ?',
      };

  String get wipeConfirmBody => switch (language) {
        AppLanguage.en =>
          'This removes your saved profile, business details, designs, and consent records from this phone.',
        AppLanguage.hi =>
          'यह इस फ़ोन से आपकी प्रोफ़ाइल, दुकान जानकारी, डिज़ाइन और सहमति रिकॉर्ड हटा देगा।',
        AppLanguage.gu =>
          'આ ફોનમાંથી તમારી પ્રોફાઇલ, દુકાનની માહિતી, ડિઝાઇન અને સંમતિ રેકોર્ડ દૂર થશે.',
      };

  String get cancelLabel => switch (language) {
        AppLanguage.en => 'Cancel',
        AppLanguage.hi => 'रद्द करें',
        AppLanguage.gu => 'રદ કરો',
      };

  String get designNameLabel => switch (language) {
        AppLanguage.en => 'Design title',
        AppLanguage.hi => 'डिज़ाइन का नाम',
        AppLanguage.gu => 'ડિઝાઇનનું નામ',
      };

  String get offerHeadlineLabel => switch (language) {
        AppLanguage.en => 'Offer headline',
        AppLanguage.hi => 'ऑफ़र हेडलाइन',
        AppLanguage.gu => 'ઓફર હેડલાઇન',
      };

  String get offerPriceLabel => switch (language) {
        AppLanguage.en => 'Price / badge',
        AppLanguage.hi => 'क़ीमत / बैज',
        AppLanguage.gu => 'કિંમત / બેજ',
      };

  String get errValidation => switch (language) {
        AppLanguage.en => 'Please check the entered details and try again.',
        AppLanguage.hi => 'कृपया दर्ज की गई जानकारी जांचें और फिर प्रयास करें।',
        AppLanguage.gu => 'કૃપા કરીને દાખલ કરેલી માહિતી તપાસો અને ફરી પ્રયાસ કરો.',
      };

  String get errStorage => switch (language) {
        AppLanguage.en => 'Could not access local storage on this device.',
        AppLanguage.hi => 'इस डिवाइस के लोकल स्टोरेज तक पहुंच नहीं सकी।',
        AppLanguage.gu => 'આ ડિવાઇસના લોકલ સ્ટોરેજ સુધી પહોંચી શકાયું નથી.',
      };

  String get errConsentRequired => switch (language) {
        AppLanguage.en => 'Please accept privacy consent before saving.',
        AppLanguage.hi => 'सेव करने से पहले कृपया गोपनीयता सहमति स्वीकार करें।',
        AppLanguage.gu => 'સેવ કરતા પહેલા કૃપા કરીને ગોપનીયતા સંમતિ સ્વીકારો.',
      };

  // OTP Coming Soon
  String get otpTitle => switch (language) {
        AppLanguage.en => 'Cloud Login (OTP +91)',
        AppLanguage.hi => 'क्लाउड लॉगिन (OTP +91)',
        AppLanguage.gu => 'ક્લાઉડ લોગિન (OTP +91)',
      };

  String get comingSoonBadge => switch (language) {
        AppLanguage.en => 'Coming soon',
        AppLanguage.hi => 'जल्द आ रहा है',
        AppLanguage.gu => 'ટૂંક સમયમાં',
      };

  String get otpComingSoonSubtitle => switch (language) {
        AppLanguage.en => 'Coming soon — designs save offline for now',
        AppLanguage.hi => 'जल्द आ रहा है — अभी डिज़ाइन ऑफ़लाइन सेव होते हैं',
        AppLanguage.gu => 'ટૂંક સમયમાં — હાલ ડિઝાઇન ઓફલાઇન સેવ થાય છે',
      };

  String get otpComingSoonBody => switch (language) {
        AppLanguage.en =>
          'OTP cloud login is coming soon. Your designs and shop details stay saved safely on this device without signing in.',
        AppLanguage.hi =>
          'OTP क्लाउड लॉगिन जल्द आ रहा है। बिना लॉगिन के आपके डिज़ाइन और दुकान की जानकारी इस डिवाइस पर सुरक्षित रहती है।',
        AppLanguage.gu =>
          'OTP ક્લાઉડ લોગિન ટૂંક સમયમાં આવી રહ્યું છે. લોગિન વગર તમારી ડિઝાઇન અને દુકાનની માહિતી આ ડિવાઇસ પર સુરક્ષિત રહે છે.',
      };

  // GO Poster Pro (₹30 / month) & Interest
  String get proPriceShort => switch (language) {
        AppLanguage.en => '₹30 / month',
        AppLanguage.hi => '₹30 / माह',
        AppLanguage.gu => '₹30 / મહિનો',
      };

  String get proTileSubtitle => switch (language) {
        AppLanguage.en => '₹30 / month • Watermark-free 300 DPI exports',
        AppLanguage.hi => '₹30 / माह • बिना वॉटरमार्क 300 DPI एक्सपोर्ट',
        AppLanguage.gu => '₹30 / મહિનો • વોટરમાર્ક વગર 300 DPI એક્સપોર્ટ',
      };

  String get proPriceNote => switch (language) {
        AppLanguage.en => '1 Month Plan • ₹30 Indian Rupees (INR)',
        AppLanguage.hi => '1 माह का प्लान • ₹30 भारतीय रुपये (INR)',
        AppLanguage.gu => '1 મહિનાનો પ્લાન • ₹30 ભારતીય રૂપિયા (INR)',
      };

  String get proInterestCta => switch (language) {
        AppLanguage.en => "I'm Interested",
        AppLanguage.hi => 'मुझे रुचि है',
        AppLanguage.gu => 'મને રસ છે',
      };

  String get proInterestTitle => switch (language) {
        AppLanguage.en => 'Register Pro Interest (₹30/mo)',
        AppLanguage.hi => 'Pro में रुचि दर्ज करें (₹30/माह)',
        AppLanguage.gu => 'Pro માટે રસ નોંધાવો (₹30/મહિનો)',
      };

  String get proInterestDefaultMessage => switch (language) {
        AppLanguage.en => 'I am interested in GO Poster Pro at ₹30/month.',
        AppLanguage.hi => 'मुझे ₹30/माह पर GO Poster Pro में रुचि है।',
        AppLanguage.gu => 'મને ₹30/મહિનાના GO Poster Pro માં રસ છે.',
      };

  String get proInterestThanksTitle => switch (language) {
        AppLanguage.en => 'Thank you for your interest!',
        AppLanguage.hi => 'आपकी रुचि के लिए धन्यवाद!',
        AppLanguage.gu => 'તમારા રસ બદલ આભાર!',
      };

  String get proInterestThanksBody => switch (language) {
        AppLanguage.en =>
          "We've noted your interest in GO Poster Pro (₹30 / month).",
        AppLanguage.hi =>
          'GO Poster Pro (₹30 / माह) में आपकी रुचि दर्ज कर ली गई है।',
        AppLanguage.gu =>
          'GO Poster Pro (₹30 / મહિનો) માટે તમારો રસ નોંધાઈ ગયો છે.',
      };

  String get doneLabel => switch (language) {
        AppLanguage.en => 'Done',
        AppLanguage.hi => 'ठीक है',
        AppLanguage.gu => 'થઈ ગયું',
      };

  // Private Share Feedback (Owner-only inbox)
  String get shareFeedback => switch (language) {
        AppLanguage.en => 'Share Feedback',
        AppLanguage.hi => 'फ़ीडबैक भेजें',
        AppLanguage.gu => 'ફીડબેક મોકલો',
      };

  String get shareFeedbackSubtitle => switch (language) {
        AppLanguage.en => 'Send ideas or report issues privately to the owner',
        AppLanguage.hi => 'सुझाव या समस्या सीधे मालिक को निजी रूप से भेजें',
        AppLanguage.gu => 'સૂચનો અથવા સમસ્યા સીધા માલિકને ખાનગી રીતે મોકલો',
      };

  String get feedbackPrivateNote => switch (language) {
        AppLanguage.en =>
          'Private: goes directly to the GO Poster owner only. Other users cannot see it.',
        AppLanguage.hi =>
          'निजी: यह सीधे केवल GO Poster के मालिक को मिलता है। कोई अन्य उपयोगकर्ता इसे नहीं देख सकता।',
        AppLanguage.gu =>
          'ખાનગી: આ સીધું ફક્ત GO Poster ના માલિકને જ મળે છે. અન્ય કોઈ યુઝર જોઈ શકશે નહીં.',
      };

  String get feedbackCategoryLabel => switch (language) {
        AppLanguage.en => 'Topic',
        AppLanguage.hi => 'विषय',
        AppLanguage.gu => 'વિષય',
      };

  String get feedbackCatGeneral => switch (language) {
        AppLanguage.en => 'Feedback',
        AppLanguage.hi => 'फ़ीडबैक',
        AppLanguage.gu => 'ફીડબેક',
      };

  String get feedbackCatBug => switch (language) {
        AppLanguage.en => 'Bug',
        AppLanguage.hi => 'बग / समस्या',
        AppLanguage.gu => 'ભૂલ / સમસ્યા',
      };

  String get feedbackCatFeature => switch (language) {
        AppLanguage.en => 'Feature',
        AppLanguage.hi => 'नया फ़ीचर',
        AppLanguage.gu => 'નવું ફીચર',
      };

  String get feedbackCatTemplate => switch (language) {
        AppLanguage.en => 'Template',
        AppLanguage.hi => 'टेम्पलेट',
        AppLanguage.gu => 'ટેમ્પ્લેટ',
      };

  String get feedbackMessageLabel => switch (language) {
        AppLanguage.en => 'Your message',
        AppLanguage.hi => 'आपका संदेश',
        AppLanguage.gu => 'તમારો સંદેશ',
      };

  String get feedbackMessageHint => switch (language) {
        AppLanguage.en => 'Tell us what you like or want improved...',
        AppLanguage.hi => 'बताएं क्या अच्छा लगा या क्या सुधार चाहिए...',
        AppLanguage.gu => 'તમને શું ગમ્યું અથવા શું સુધારવું છે તે લખો...',
      };

  String get feedbackContactLabel => switch (language) {
        AppLanguage.en => 'Phone or email (optional)',
        AppLanguage.hi => 'फ़ोन या ईमेल (वैकल्पिक)',
        AppLanguage.gu => 'ફોન અથવા ઇમેઇલ (વૈકલ્પિક)',
      };

  String get feedbackContactHint => switch (language) {
        AppLanguage.en => 'Only if you want a reply',
        AppLanguage.hi => 'केवल यदि आप उत्तर चाहते हैं',
        AppLanguage.gu => 'ફક્ત જો તમે જવાબ ઈચ્છતા હોવ',
      };

  String get sendFeedback => switch (language) {
        AppLanguage.en => 'Send privately',
        AppLanguage.hi => 'निजी रूप से भेजें',
        AppLanguage.gu => 'ખાનગી રીતે મોકલો',
      };

  String get feedbackEmptyError => switch (language) {
        AppLanguage.en => 'Please write a short message first.',
        AppLanguage.hi => 'कृपया पहले एक छोटा संदेश लिखें।',
        AppLanguage.gu => 'કૃપા કરીને પહેલા ટૂંકો સંદેશ લખો.',
      };

  String get feedbackSentSuccess => switch (language) {
        AppLanguage.en => 'Sent directly to the GO Poster owner. Thank you!',
        AppLanguage.hi => 'सीधे GO Poster के मालिक को भेज दिया गया। धन्यवाद!',
        AppLanguage.gu => 'સીધું GO Poster ના માલિકને મોકલાઈ ગયું. આભાર!',
      };

  String get feedbackBackendNotLinked => switch (language) {
        AppLanguage.en =>
          'Direct inbox is not connected in this preview build yet. Once Supabase is linked, submissions reach the owner directly.',
        AppLanguage.hi =>
          'इस प्रीव्यू बिल्ड में डायरेक्ट इनबॉक्स अभी जुड़ा नहीं है। Supabase जुड़ते ही संदेश सीधे मालिक तक पहुंचेंगे।',
        AppLanguage.gu =>
          'આ પ્રિવ્યૂ બિલ્ડમાં ડાયરેક્ટ ઇનબોક્સ હજુ જોડાયેલું નથી. Supabase જોડાતા જ સંદેશા સીધા માલિકને મળશે.',
      };

  String get feedbackFailed => switch (language) {
        AppLanguage.en => 'Could not send right now. Please try again later.',
        AppLanguage.hi => 'अभी भेजा नहीं जा सका। कृपया बाद में प्रयास करें।',
        AppLanguage.gu => 'હમણાં મોકલી શકાયું નથી. કૃપા કરીને પછી પ્રયાસ કરો.',
      };

  String get copyMessage => switch (language) {
        AppLanguage.en => 'Copy message',
        AppLanguage.hi => 'संदेश कॉपी करें',
        AppLanguage.gu => 'સંદેશ કોપી કરો',
      };

  String get copiedMessage => switch (language) {
        AppLanguage.en => 'Copied to clipboard.',
        AppLanguage.hi => 'क्लिपबोर्ड पर कॉपी हो गया।',
        AppLanguage.gu => 'ક્લિપબોર્ડ પર કોપી થયું.',
      };
}
