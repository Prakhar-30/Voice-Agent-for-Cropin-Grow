import json, sys
out = sys.argv[1]
# English concept -> per-language list of spoken forms (native script + common romanisations)
LEX = {
 'hi': {
  'farmer': ['किसान','किसानों','kisan','kisaan'], 'name': ['नाम','naam'], 'mobile number': ['मोबाइल नंबर','फोन नंबर','मोबाइल','फ़ोन नंबर'],
  'project': ['परियोजना','प्रोजेक्ट'], 'village': ['गांव','गाँव','gaon','gaanv'], 'district': ['जिला','ज़िला','zila'], 'state': ['राज्य'],
  'address': ['पता'], 'pin code': ['पिन कोड','पिनकोड'], 'gender': ['लिंग'], 'male': ['पुरुष','आदमी'], 'female': ['महिला','औरत','स्त्री'],
  "father name": ['पिता का नाम','पिता'], 'date of birth': ['जन्म तिथि','जन्मतिथि'],
  'assets': ['एसेट्स','संपत्ति','खेतों','प्लॉट्स'], 'asset': ['एसेट','खेत','प्लॉट'], 'plot': ['प्लाट'], 'tasks': ['काम','टास्क'], 'reports': ['रिपोर्ट','रिपोर्ट्स'],
  'alert': ['अलर्ट','चेतावनी'], 'alerts': ['अलर्ट्स'], 'area': ['क्षेत्र','क्षेत्रफल','रकबा'], 'acres': ['एकड़','एकड़'], 'hectare': ['हेक्टेयर'],
  'soil': ['मिट्टी','मिट्टी का प्रकार'], 'irrigation': ['सिंचाई'], 'bore well': ['बोरवेल','बोर वेल','ट्यूबवेल'], 'canal': ['नहर'], 'drip': ['ड्रिप'],
  'harvest loss': ['फसल नुकसान','नुकसान'], 'percent': ['प्रतिशत','परसेंट'], 'comments': ['टिप्पणी'],
  'crop health': ['फसल स्वास्थ्य','फसल की सेहत','फसल की हालत'], 'weather': ['मौसम'], 'yield': ['उपज','पैदावार'], 'advisory': ['सलाह'],
  'open': ['खोलो','खोलें','kholo','dikhao','दिखाओ','दिखाएं'], 'search': ['खोजो','ढूंढो','खोजें','dhundo'], 'add': ['जोड़ो','जोड़ें','jodo'],
  'raise': ['दर्ज करो','उठाओ'], 'submit': ['सबमिट','जमा करो','सेव करो'], 'tell me': ['बताओ','बताइए','batao'],
  'how many': ['कितने','कितनी','kitne'], 'yes': ['हाँ','हां','जी हाँ','haan','ha'], 'no': ['नहीं','nahi','na'], 'cancel': ['रद्द करो','बंद करो'],
  "what's left": ['क्या बचा है','क्या बाकी है'], 'help': ['मदद','सहायता'], 'and': ['और','aur'], 
  'zero':['शून्य'],'one':['एक'],'two':['दो'],'three':['तीन'],'four':['चार'],'five':['पांच','पाँच'],'six':['छह','छः'],'seven':['सात'],'eight':['आठ'],'nine':['नौ'],'ten':['दस'],
 },
 'ta': {
  'farmer': ['விவசாயி','விவசாயிகள்'], 'name': ['பெயர்'], 'mobile number': ['மொபைல் எண்','கைபேசி எண்','தொலைபேசி எண்'], 'project': ['திட்டம்'],
  'village': ['கிராமம்','ஊர்'], 'district': ['மாவட்டம்'], 'state': ['மாநிலம்'], 'address': ['முகவரி'], 'pin code': ['பின் கோடு','அஞ்சல் குறியீடு'],
  'male': ['ஆண்'], 'female': ['பெண்'], 'gender': ['பாலினம்'], 'assets': ['சொத்துக்கள்','நிலங்கள்'], 'asset': ['சொத்து','நிலம்','வயல்'], 'tasks': ['பணிகள்'],
  'reports': ['அறிக்கைகள்'], 'alert': ['எச்சரிக்கை'], 'area': ['பரப்பளவு'], 'acres': ['ஏக்கர்'], 'soil': ['மண்'], 'irrigation': ['பாசனம்','நீர்ப்பாசனம்'],
  'bore well': ['போர்வெல்','ஆழ்துளை கிணறு'], 'harvest loss': ['அறுவடை இழப்பு','இழப்பு'], 'percent': ['சதவீதம்'],
  'crop health': ['பயிர் ஆரோக்கியம்'], 'weather': ['வானிலை'], 'yield': ['மகசூல்'], 'advisory': ['ஆலோசனை'],
  'open': ['திற','திறக்கவும்','காட்டு'], 'search': ['தேடு','தேடவும்'], 'add': ['சேர்','சேர்க்கவும்'], 'submit': ['சமர்ப்பி'], 'tell me': ['சொல்லு','சொல்லுங்கள்'],
  'how many': ['எத்தனை'], 'yes': ['ஆம்','ஆமாம்','சரி'], 'no': ['இல்லை','வேண்டாம்'], 'cancel': ['ரத்து'], 'help': ['உதவி'], 'and': ['மற்றும்'],
  'one':['ஒன்று'],'two':['இரண்டு'],'three':['மூன்று'],'four':['நான்கு'],'five':['ஐந்து'],'six':['ஆறு'],'seven':['ஏழு'],'eight':['எட்டு'],'nine':['ஒன்பது'],'ten':['பத்து'],'zero':['பூஜ்ஜியம்'],
 },
 'te': {
  'farmer': ['రైతు','రైతులు'], 'name': ['పేరు'], 'mobile number': ['మొబైల్ నంబర్','ఫోన్ నంబర్'], 'project': ['ప్రాజెక్ట్'], 'village': ['గ్రామం','ఊరు'],
  'district': ['జిల్లా'], 'state': ['రాష్ట్రం'], 'address': ['చిరునామా'], 'pin code': ['పిన్ కోడ్'], 'male': ['పురుషుడు','మగ'], 'female': ['స్త్రీ','ఆడ'],
  'assets': ['ఆస్తులు','పొలాలు'], 'asset': ['ఆస్తి','పొలం'], 'tasks': ['పనులు'], 'reports': ['నివేదికలు','రిపోర్టులు'], 'alert': ['హెచ్చరిక'],
  'area': ['విస్తీర్ణం'], 'acres': ['ఎకరాలు','ఎకరం'], 'soil': ['నేల','మట్టి'], 'irrigation': ['నీటిపారుదల'], 'bore well': ['బోరు బావి','బోర్వెల్'],
  'harvest loss': ['పంట నష్టం','నష్టం'], 'percent': ['శాతం'], 'crop health': ['పంట ఆరోగ్యం'], 'weather': ['వాతావరణం'], 'yield': ['దిగుబడి'], 'advisory': ['సలహా'],
  'open': ['తెరువు','చూపించు'], 'search': ['వెతుకు'], 'add': ['జోడించు','చేర్చు'], 'submit': ['సమర్పించు'], 'tell me': ['చెప్పు'], 'how many': ['ఎన్ని'],
  'yes': ['అవును','సరే'], 'no': ['కాదు','వద్దు'], 'cancel': ['రద్దు'], 'help': ['సహాయం'], 'and': ['మరియు'],
  'one':['ఒకటి'],'two':['రెండు'],'three':['మూడు'],'four':['నాలుగు'],'five':['ఐదు'],'six':['ఆరు'],'seven':['ఏడు'],'eight':['ఎనిమిది'],'nine':['తొమ్మిది'],'ten':['పది'],'zero':['సున్నా'],
 },
 'kn': {
  'farmer': ['ರೈತ','ರೈತರು'], 'name': ['ಹೆಸರು'], 'mobile number': ['ಮೊಬೈಲ್ ಸಂಖ್ಯೆ','ಮೊಬೈಲ್ ನಂಬರ್','ಫೋನ್ ನಂಬರ್'], 'project': ['ಯೋಜನೆ','ಪ್ರಾಜೆಕ್ಟ್'],
  'village': ['ಗ್ರಾಮ','ಹಳ್ಳಿ','ಊರು'], 'district': ['ಜಿಲ್ಲೆ'], 'state': ['ರಾಜ್ಯ'], 'address': ['ವಿಳಾಸ'], 'pin code': ['ಪಿನ್ ಕೋಡ್'], 'male': ['ಗಂಡು','ಪುರುಷ'], 'female': ['ಹೆಣ್ಣು','ಮಹಿಳೆ'],
  'assets': ['ಆಸ್ತಿಗಳು','ಹೊಲಗಳು'], 'asset': ['ಆಸ್ತಿ','ಹೊಲ','ಜಮೀನು'], 'tasks': ['ಕೆಲಸಗಳು'], 'reports': ['ವರದಿಗಳು'], 'alert': ['ಎಚ್ಚರಿಕೆ'],
  'area': ['ವಿಸ್ತೀರ್ಣ'], 'acres': ['ಎಕರೆ'], 'soil': ['ಮಣ್ಣು'], 'irrigation': ['ನೀರಾವರಿ'], 'bore well': ['ಬೋರ್ವೆಲ್','ಕೊಳವೆ ಬಾವಿ'],
  'harvest loss': ['ಬೆಳೆ ನಷ್ಟ','ನಷ್ಟ'], 'percent': ['ಶೇಕಡಾ'], 'crop health': ['ಬೆಳೆ ಆರೋಗ್ಯ'], 'weather': ['ಹವಾಮಾನ'], 'yield': ['ಇಳುವರಿ'], 'advisory': ['ಸಲಹೆ'],
  'open': ['ತೆರೆ','ತೋರಿಸು'], 'search': ['ಹುಡುಕು'], 'add': ['ಸೇರಿಸು'], 'submit': ['ಸಲ್ಲಿಸು'], 'tell me': ['ಹೇಳು'], 'how many': ['ಎಷ್ಟು'],
  'yes': ['ಹೌದು','ಸರಿ'], 'no': ['ಇಲ್ಲ','ಬೇಡ'], 'cancel': ['ರದ್ದು'], 'help': ['ಸಹಾಯ'], 'and': ['ಮತ್ತು'],
  'one':['ಒಂದು'],'two':['ಎರಡು'],'three':['ಮೂರು'],'four':['ನಾಲ್ಕು'],'five':['ಐದು'],'six':['ಆರು'],'seven':['ಏಳು'],'eight':['ಎಂಟು'],'nine':['ಒಂಬತ್ತು'],'ten':['ಹತ್ತು'],'zero':['ಸೊನ್ನೆ'],
 },
 'ml': {
  'farmer': ['കർഷകൻ','കർഷകർ'], 'name': ['പേര്'], 'mobile number': ['മൊബൈൽ നമ്പർ','ഫോൺ നമ്പർ'], 'project': ['പദ്ധതി','പ്രോജക്റ്റ്'], 'village': ['ഗ്രാമം'],
  'district': ['ജില്ല'], 'state': ['സംസ്ഥാനം'], 'address': ['വിലാസം'], 'pin code': ['പിൻ കോഡ്'], 'male': ['പുരുഷൻ'], 'female': ['സ്ത്രീ'],
  'assets': ['ആസ്തികൾ','കൃഷിയിടങ്ങൾ'], 'asset': ['ആസ്തി','കൃഷിയിടം'], 'tasks': ['ജോലികൾ'], 'reports': ['റിപ്പോർട്ടുകൾ'], 'alert': ['മുന്നറിയിപ്പ്'],
  'area': ['വിസ്തീർണ്ണം'], 'acres': ['ഏക്കർ'], 'soil': ['മണ്ണ്'], 'irrigation': ['ജലസേചനം'], 'bore well': ['കുഴൽക്കിണർ'], 'harvest loss': ['വിളനഷ്ടം','നഷ്ടം'],
  'percent': ['ശതമാനം'], 'crop health': ['വിള ആരോഗ്യം'], 'weather': ['കാലാവസ്ഥ'], 'yield': ['വിളവ്'], 'advisory': ['ഉപദേശം'],
  'open': ['തുറക്കുക','കാണിക്കുക'], 'search': ['തിരയുക'], 'add': ['ചേർക്കുക'], 'submit': ['സമർപ്പിക്കുക'], 'tell me': ['പറയൂ'], 'how many': ['എത്ര'],
  'yes': ['അതെ','ശരി'], 'no': ['ഇല്ല','വേണ്ട'], 'cancel': ['റദ്ദാക്കുക'], 'help': ['സഹായം'], 'and': ['ഒപ്പം','കൂടാതെ'],
  'one':['ഒന്ന്'],'two':['രണ്ട്'],'three':['മൂന്ന്'],'four':['നാല്'],'five':['അഞ്ച്'],'six':['ആറ്'],'seven':['ഏഴ്'],'eight':['എട്ട്'],'nine':['ഒമ്പത്'],'ten':['പത്ത്'],'zero':['പൂജ്യം'],
 },
 'pa': {
  'farmer': ['ਕਿਸਾਨ'], 'name': ['ਨਾਮ','ਨਾਂ'], 'mobile number': ['ਮੋਬਾਈਲ ਨੰਬਰ','ਫ਼ੋਨ ਨੰਬਰ'], 'project': ['ਪ੍ਰੋਜੈਕਟ'], 'village': ['ਪਿੰਡ'], 'district': ['ਜ਼ਿਲ੍ਹਾ'],
  'state': ['ਰਾਜ'], 'address': ['ਪਤਾ'], 'pin code': ['ਪਿੰਨ ਕੋਡ'], 'male': ['ਮਰਦ','ਪੁਰਸ਼'], 'female': ['ਔਰਤ','ਇਸਤਰੀ'], 'assets': ['ਖੇਤ','ਜਾਇਦਾਦਾਂ'],
  'asset': ['ਜਾਇਦਾਦ','ਪਲਾਟ'], 'tasks': ['ਕੰਮ'], 'reports': ['ਰਿਪੋਰਟਾਂ'], 'alert': ['ਚੇਤਾਵਨੀ','ਅਲਰਟ'], 'area': ['ਰਕਬਾ','ਖੇਤਰਫਲ'], 'acres': ['ਏਕੜ','ਕਿੱਲੇ'],
  'soil': ['ਮਿੱਟੀ'], 'irrigation': ['ਸਿੰਚਾਈ'], 'bore well': ['ਬੋਰਵੈੱਲ','ਟਿਊਬਵੈੱਲ'], 'canal': ['ਨਹਿਰ'], 'harvest loss': ['ਫ਼ਸਲ ਨੁਕਸਾਨ','ਨੁਕਸਾਨ'], 'percent': ['ਪ੍ਰਤੀਸ਼ਤ'],
  'crop health': ['ਫ਼ਸਲ ਦੀ ਸਿਹਤ'], 'weather': ['ਮੌਸਮ'], 'yield': ['ਝਾੜ'], 'advisory': ['ਸਲਾਹ'], 'open': ['ਖੋਲ੍ਹੋ','ਦਿਖਾਓ'], 'search': ['ਲੱਭੋ'], 'add': ['ਜੋੜੋ'],
  'submit': ['ਜਮ੍ਹਾਂ ਕਰੋ'], 'tell me': ['ਦੱਸੋ'], 'how many': ['ਕਿੰਨੇ'], 'yes': ['ਹਾਂ','ਜੀ'], 'no': ['ਨਹੀਂ'], 'cancel': ['ਰੱਦ ਕਰੋ'], 'help': ['ਮਦਦ'],
  'and': ['ਅਤੇ','ਤੇ'], 'is': ['ਹੈ'], 'of': ['ਦਾ','ਦੀ','ਦੇ'],
  'one':['ਇੱਕ'],'two':['ਦੋ'],'three':['ਤਿੰਨ'],'four':['ਚਾਰ'],'five':['ਪੰਜ'],'six':['ਛੇ'],'seven':['ਸੱਤ'],'eight':['ਅੱਠ'],'nine':['ਨੌਂ'],'ten':['ਦਸ'],'zero':['ਸਿਫ਼ਰ'],
 },
 'bn': {
  'farmer': ['কৃষক','চাষি'], 'name': ['নাম'], 'mobile number': ['মোবাইল নম্বর','ফোন নম্বর'], 'project': ['প্রকল্প','প্রজেক্ট'], 'village': ['গ্রাম'],
  'district': ['জেলা'], 'state': ['রাজ্য'], 'address': ['ঠিকানা'], 'pin code': ['পিন কোড'], 'male': ['পুরুষ'], 'female': ['মহিলা'], 'assets': ['জমিগুলি','সম্পদ'],
  'asset': ['জমি','প্লট'], 'tasks': ['কাজ'], 'reports': ['রিপোর্ট'], 'alert': ['সতর্কতা'], 'area': ['এলাকা','আয়তন'], 'acres': ['একর'], 'soil': ['মাটি'],
  'irrigation': ['সেচ'], 'bore well': ['বোরওয়েল','নলকূপ'], 'harvest loss': ['ফসলের ক্ষতি','ক্ষতি'], 'percent': ['শতাংশ'], 'crop health': ['ফসলের স্বাস্থ্য'],
  'weather': ['আবহাওয়া'], 'yield': ['ফলন'], 'advisory': ['পরামর্শ'], 'open': ['খোলো','খুলুন','দেখাও'], 'search': ['খোঁজো','খুঁজুন'], 'add': ['যোগ করো','যোগ করুন'],
  'submit': ['জমা দাও'], 'tell me': ['বলো','বলুন'], 'how many': ['কতগুলো','কত'], 'yes': ['হ্যাঁ'], 'no': ['না'], 'cancel': ['বাতিল'], 'help': ['সাহায্য'], 'and': ['এবং','আর'],
  'is': ['হল','হলো'], 'of': ['এর'],
  'one':['এক'],'two':['দুই'],'three':['তিন'],'four':['চার'],'five':['পাঁচ'],'six':['ছয়'],'seven':['সাত'],'eight':['আট'],'nine':['নয়'],'ten':['দশ'],'zero':['শূন্য'],
 },
 'gu': {
  'farmer': ['ખેડૂત'], 'name': ['નામ'], 'mobile number': ['મોબાઇલ નંબર','ફોન નંબર'], 'project': ['પ્રોજેક્ટ','યોજના'], 'village': ['ગામ'], 'district': ['જિલ્લો'],
  'state': ['રાજ્ય'], 'address': ['સરનામું'], 'pin code': ['પિન કોડ'], 'male': ['પુરુષ'], 'female': ['સ્ત્રી','મહિલા'], 'assets': ['ખેતરો','મિલકતો'],
  'asset': ['ખેતર','મિલકત','પ્લોટ'], 'tasks': ['કામ'], 'reports': ['રિપોર્ટ'], 'alert': ['ચેતવણી'], 'area': ['વિસ્તાર'], 'acres': ['એકર'], 'soil': ['માટી','જમીન'],
  'irrigation': ['સિંચાઈ'], 'bore well': ['બોરવેલ','બોર'], 'harvest loss': ['પાક નુકસાન','નુકસાન'], 'percent': ['ટકા'], 'crop health': ['પાક આરોગ્ય'],
  'weather': ['હવામાન'], 'yield': ['ઉત્પાદન','ઉપજ'], 'advisory': ['સલાહ'], 'open': ['ખોલો','બતાવો'], 'search': ['શોધો'], 'add': ['ઉમેરો'], 'submit': ['સબમિટ કરો'],
  'tell me': ['કહો'], 'how many': ['કેટલા'], 'yes': ['હા'], 'no': ['ના'], 'cancel': ['રદ કરો'], 'help': ['મદદ'], 'and': ['અને'], 'is': ['છે'], 'of': ['નું','ની','નો','ના'],
  'one':['એક'],'two':['બે'],'three':['ત્રણ'],'four':['ચાર'],'five':['પાંચ'],'six':['છ'],'seven':['સાત'],'eight':['આઠ'],'nine':['નવ'],'ten':['દસ'],'zero':['શૂન્ય'],
 },
 'es': {
  'farmer': ['agricultor','agricultora','productor','campesino'], 'farmers': ['agricultores','productores'], 'name': ['nombre'], 'mobile number': ['número de móvil','número de celular','celular','teléfono','móvil'],
  'project': ['proyecto'], 'village': ['pueblo','localidad','aldea'], 'district': ['distrito','municipio'], 'state': ['estado','provincia'], 'address': ['dirección'],
  'pin code': ['código postal'], 'male': ['hombre','masculino'], 'female': ['mujer','femenino'], 'assets': ['parcelas','activos','predios'], 'asset': ['parcela','activo','predio'],
  'tasks': ['tareas'], 'reports': ['reportes','informes'], 'alert': ['alerta'], 'alerts': ['alertas'], 'area': ['área','superficie'], 'acres': ['acres'], 'hectare': ['hectáreas','hectárea'],
  'soil': ['suelo'], 'irrigation': ['riego'], 'bore well': ['pozo'], 'canal': ['canal'], 'drip': ['goteo'], 'harvest loss': ['pérdida de cosecha','pérdida'], 'percent': ['por ciento'],
  'comments': ['comentarios','comentario'], 'crop health': ['salud del cultivo'], 'weather': ['clima','tiempo'], 'yield': ['rendimiento'], 'advisory': ['recomendación','consejo'],
  'open': ['abrir','abre','muestra','mostrar'], 'search': ['buscar','busca'], 'add': ['agregar','añadir','agrega'], 'raise': ['levantar','crear'], 'submit': ['enviar','guardar'],
  'tell me': ['dime'], 'how many': ['cuántos','cuantos','cuántas'], 'yes': ['sí','si','claro'], 'no': ['no'], 'cancel': ['cancelar'], 'help': ['ayuda'], 'and': ['y'], 'is': ['es'], 'of': ['de','del'], 'the': ['el','la','los','las'], 'my': ['mis','mi'],
  'zero':['cero'],'one':['uno','una'],'two':['dos'],'three':['tres'],'four':['cuatro'],'five':['cinco'],'six':['seis'],'seven':['siete'],'eight':['ocho'],'nine':['nueve'],'ten':['diez'],
 },
 'fr': {
  'farmer': ['agriculteur','agricultrice','exploitant'], 'farmers': ['agriculteurs'], 'name': ['nom'], 'mobile number': ['numéro de portable','numéro de téléphone','portable','téléphone'],
  'project': ['projet'], 'village': ['village'], 'district': ['district','département'], 'state': ['état','région'], 'address': ['adresse'], 'pin code': ['code postal'],
  'male': ['homme','masculin'], 'female': ['femme','féminin'], 'assets': ['parcelles'], 'asset': ['parcelle'], 'tasks': ['tâches'], 'reports': ['rapports'], 'alert': ['alerte'], 'alerts': ['alertes'],
  'area': ['surface','superficie'], 'acres': ['acres'], 'hectare': ['hectares','hectare'], 'soil': ['sol'], 'irrigation': ['irrigation'], 'bore well': ['forage','puits'], 'drip': ['goutte à goutte'],
  'harvest loss': ['perte de récolte','perte'], 'percent': ['pour cent'], 'comments': ['commentaires','commentaire'], 'crop health': ['santé de la culture','santé des cultures'],
  'weather': ['météo','temps'], 'yield': ['rendement'], 'advisory': ['conseil'], 'open': ['ouvrir','ouvre','affiche','afficher'], 'search': ['chercher','cherche','rechercher'],
  'add': ['ajouter','ajoute'], 'raise': ['signaler','créer'], 'submit': ['envoyer','enregistrer'], 'tell me': ['dis-moi','dites-moi'], 'how many': ['combien de','combien'],
  'yes': ['oui','d\'accord'], 'no': ['non'], 'cancel': ['annuler'], 'help': ['aide'], 'and': ['et'], 'is': ['est'], 'of': ['de','du','des'], 'the': ['le','la','les'], 'my': ['mes','mon','ma'],
  'zero':['zéro'],'one':['un','une'],'two':['deux'],'three':['trois'],'four':['quatre'],'five':['cinq'],'six':['six'],'seven':['sept'],'eight':['huit'],'nine':['neuf'],'ten':['dix'],
 },
 'de': {
  'farmer': ['landwirt','landwirtin','bauer','bäuerin'], 'farmers': ['landwirte','bauern'], 'name': ['name'], 'mobile number': ['handynummer','mobilnummer','telefonnummer','handy'],
  'project': ['projekt'], 'village': ['dorf','ort'], 'district': ['bezirk','kreis','landkreis'], 'state': ['bundesland','staat'], 'address': ['adresse','anschrift'], 'pin code': ['postleitzahl','plz'],
  'male': ['männlich','mann'], 'female': ['weiblich','frau'], 'assets': ['felder','flächen','parzellen'], 'asset': ['feld','fläche','parzelle'], 'tasks': ['aufgaben'], 'reports': ['berichte'],
  'alert': ['warnung','alarm'], 'alerts': ['warnungen'], 'area': ['fläche','größe'], 'acres': ['acres','morgen'], 'hectare': ['hektar'], 'soil': ['boden'], 'irrigation': ['bewässerung'],
  'bore well': ['brunnen','bohrbrunnen'], 'drip': ['tröpfchen'], 'harvest loss': ['ernteverlust','verlust'], 'percent': ['prozent'], 'comments': ['kommentar','bemerkung'],
  'crop health': ['pflanzengesundheit','gesundheit der kultur'], 'weather': ['wetter'], 'yield': ['ertrag'], 'advisory': ['empfehlung','beratung'],
  'open': ['öffne','öffnen','zeige','zeig'], 'search': ['suche','suchen','finde'], 'add': ['füge','hinzufügen','neuer','neue'], 'raise': ['melde','erstelle'], 'submit': ['absenden','speichern'],
  'tell me': ['sag mir'], 'how many': ['wie viele'], 'yes': ['ja','genau'], 'no': ['nein'], 'cancel': ['abbrechen'], 'help': ['hilfe'], 'and': ['und'], 'is': ['ist'], 'of': ['von','vom'], 'the': ['die','der','das','den'], 'my': ['meine','mein'],
  'zero':['null'],'one':['eins','ein','eine'],'two':['zwei'],'three':['drei'],'four':['vier'],'five':['fünf'],'six':['sechs'],'seven':['sieben'],'eight':['acht'],'nine':['neun'],'ten':['zehn'],
 },
}
P = {
 'hi': {'greeting_first':'नमस्ते! मैं आपका Grow सहायक हूँ। मैं किसान और खेत ढूंढ सकता हूँ, फ़ॉर्म भर सकता हूँ, अलर्ट दर्ज कर सकता हूँ और आपके खेतों के बारे में सवालों के जवाब दे सकता हूँ।','greeting_return':'बताइए, मैं क्या मदद करूँ?','listening':'सुन रहा हूँ…','not_understood':'माफ़ कीजिए, मैं समझ नहीं पाया। कृपया दोबारा बोलिए।','opening':'{screen} खोल रहा हूँ।','cancelled':'ठीक है, रद्द कर दिया।','form_intro':'{form} की जानकारी किसी भी क्रम में बोलिए। मैं भर दूँगा और बताऊँगा क्या बाकी है।','filled':'भर दिया: {list}।','check':'कृपया {field} जाँच लें, मैंने सुना: {value}।','left':'अभी बाकी है: {list}।','all_done':'सभी ज़रूरी जानकारी भर गई है। तैयार हों तो "सबमिट" बोलिए।','confirm_submit':'क्या मैं सबमिट कर दूँ?','submitted':'सफलतापूर्वक सेव हो गया।','photos':'फ़ोटो स्क्रीन पर लेनी होंगी। "Take Photos" दबाइए।','pack_ready':'हिन्दी तैयार है। बोलिए, मैं सुन रहा हूँ।','found_n':'मुझे {n} परिणाम मिले।','no_match':'मुझे {query} नहीं मिला।','done':'हो गया।'},
 'ta': {'greeting_first':'வணக்கம்! நான் உங்கள் Grow உதவியாளர். விவசாயிகள் மற்றும் நிலங்களைத் தேடவும், படிவங்களை நிரப்பவும், எச்சரிக்கைகளைப் பதிவு செய்யவும் உதவுவேன்.','greeting_return':'நான் எப்படி உதவலாம்?','listening':'கேட்கிறேன்…','not_understood':'மன்னிக்கவும், புரியவில்லை. மீண்டும் சொல்லுங்கள்.','opening':'{screen} திறக்கிறேன்.','cancelled':'சரி, ரத்து செய்தேன்.','form_intro':'{form} விவரங்களை எந்த வரிசையிலும் சொல்லுங்கள். நிரப்பி மீதியைச் சொல்வேன்.','filled':'நிரப்பப்பட்டது: {list}.','check':'{field} சரிபார்க்கவும், நான் கேட்டது: {value}.','left':'இன்னும் மீதம்: {list}.','all_done':'தேவையான அனைத்தும் நிரப்பப்பட்டது. தயாரானதும் "சமர்ப்பி" என்று சொல்லுங்கள்.','confirm_submit':'சமர்ப்பிக்கட்டுமா?','submitted':'வெற்றிகரமாக சேமிக்கப்பட்டது.','photos':'புகைப்படங்களை திரையில் எடுக்க வேண்டும்.','pack_ready':'தமிழ் தயார். சொல்லுங்கள், கேட்கிறேன்.','found_n':'{n} முடிவுகள் கிடைத்தன.','no_match':'{query} கிடைக்கவில்லை.','done':'முடிந்தது.'},
 'te': {'greeting_first':'నమస్కారం! నేను మీ Grow సహాయకుడిని. రైతులు, పొలాలు వెతకడం, ఫారాలు నింపడం, హెచ్చరికలు నమోదు చేయడంలో సహాయం చేస్తాను.','greeting_return':'నేను ఎలా సహాయం చేయగలను?','listening':'వింటున్నాను…','not_understood':'క్షమించండి, అర్థం కాలేదు. మళ్ళీ చెప్పండి.','opening':'{screen} తెరుస్తున్నాను.','cancelled':'సరే, రద్దు చేశాను.','form_intro':'{form} వివరాలు ఏ క్రమంలోనైనా చెప్పండి. నింపి మిగిలినవి చెబుతాను.','filled':'నింపాను: {list}.','check':'దయచేసి {field} చూడండి, నేను విన్నది: {value}.','left':'ఇంకా మిగిలినవి: {list}.','all_done':'అవసరమైనవన్నీ నింపబడ్డాయి. సిద్ధమైతే "సమర్పించు" అనండి.','confirm_submit':'సమర్పించమంటారా?','submitted':'విజయవంతంగా సేవ్ అయింది.','photos':'ఫోటోలు స్క్రీన్‌పై తీయాలి.','pack_ready':'తెలుగు సిద్ధంగా ఉంది. చెప్పండి, వింటున్నాను.','found_n':'{n} ఫలితాలు దొరికాయి.','no_match':'{query} దొరకలేదు.','done':'పూర్తయింది.'},
 'kn': {'greeting_first':'ನಮಸ್ಕಾರ! ನಾನು ನಿಮ್ಮ Grow ಸಹಾಯಕ. ರೈತರು ಮತ್ತು ಹೊಲಗಳನ್ನು ಹುಡುಕಲು, ಫಾರ್ಮ್ ತುಂಬಲು, ಎಚ್ಚರಿಕೆ ದಾಖಲಿಸಲು ಸಹಾಯ ಮಾಡುತ್ತೇನೆ.','greeting_return':'ನಾನು ಹೇಗೆ ಸಹಾಯ ಮಾಡಲಿ?','listening':'ಕೇಳುತ್ತಿದ್ದೇನೆ…','not_understood':'ಕ್ಷಮಿಸಿ, ಅರ್ಥವಾಗಲಿಲ್ಲ. ಮತ್ತೊಮ್ಮೆ ಹೇಳಿ.','opening':'{screen} ತೆರೆಯುತ್ತಿದ್ದೇನೆ.','cancelled':'ಸರಿ, ರದ್ದು ಮಾಡಿದೆ.','form_intro':'{form} ವಿವರಗಳನ್ನು ಯಾವುದೇ ಕ್ರಮದಲ್ಲಿ ಹೇಳಿ. ತುಂಬಿ ಉಳಿದದ್ದನ್ನು ಹೇಳುತ್ತೇನೆ.','filled':'ತುಂಬಿದೆ: {list}.','check':'ದಯವಿಟ್ಟು {field} ಪರಿಶೀಲಿಸಿ, ನಾನು ಕೇಳಿದ್ದು: {value}.','left':'ಇನ್ನೂ ಬಾಕಿ: {list}.','all_done':'ಅಗತ್ಯವಿರುವ ಎಲ್ಲವೂ ತುಂಬಿದೆ. ಸಿದ್ಧವಾದಾಗ "ಸಲ್ಲಿಸು" ಎನ್ನಿ.','confirm_submit':'ಸಲ್ಲಿಸಲೇ?','submitted':'ಯಶಸ್ವಿಯಾಗಿ ಉಳಿಸಲಾಗಿದೆ.','photos':'ಫೋಟೋಗಳನ್ನು ಪರದೆಯ ಮೇಲೆ ತೆಗೆಯಬೇಕು.','pack_ready':'ಕನ್ನಡ ಸಿದ್ಧವಾಗಿದೆ. ಹೇಳಿ, ಕೇಳುತ್ತಿದ್ದೇನೆ.','found_n':'{n} ಫಲಿತಾಂಶಗಳು ಸಿಕ್ಕಿವೆ.','no_match':'{query} ಸಿಗಲಿಲ್ಲ.','done':'ಆಯಿತು.'},
 'ml': {'greeting_first':'നമസ്കാരം! ഞാൻ നിങ്ങളുടെ Grow സഹായിയാണ്. കർഷകരെയും കൃഷിയിടങ്ങളെയും കണ്ടെത്താനും ഫോമുകൾ പൂരിപ്പിക്കാനും മുന്നറിയിപ്പുകൾ രേഖപ്പെടുത്താനും സഹായിക്കും.','greeting_return':'ഞാൻ എങ്ങനെ സഹായിക്കണം?','listening':'കേൾക്കുന്നു…','not_understood':'ക്ഷമിക്കണം, മനസ്സിലായില്ല. വീണ്ടും പറയൂ.','opening':'{screen} തുറക്കുന്നു.','cancelled':'ശരി, റദ്ദാക്കി.','form_intro':'{form} വിവരങ്ങൾ ഏത് ക്രമത്തിലും പറയൂ. ഞാൻ പൂരിപ്പിച്ച് ബാക്കി പറയാം.','filled':'പൂരിപ്പിച്ചു: {list}.','check':'ദയവായി {field} പരിശോധിക്കൂ, ഞാൻ കേട്ടത്: {value}.','left':'ഇനി ബാക്കി: {list}.','all_done':'ആവശ്യമുള്ളതെല്ലാം പൂരിപ്പിച്ചു. തയ്യാറാകുമ്പോൾ "സമർപ്പിക്കുക" എന്ന് പറയൂ.','confirm_submit':'സമർപ്പിക്കട്ടെ?','submitted':'വിജയകരമായി സേവ് ചെയ്തു.','photos':'ഫോട്ടോകൾ സ്ക്രീനിൽ എടുക്കണം.','pack_ready':'മലയാളം തയ്യാറാണ്. പറയൂ, കേൾക്കുന്നു.','found_n':'{n} ഫലങ്ങൾ കണ്ടെത്തി.','no_match':'{query} കണ്ടെത്തിയില്ല.','done':'കഴിഞ്ഞു.'},
 'pa': {'greeting_first':'ਸਤ ਸ੍ਰੀ ਅਕਾਲ! ਮੈਂ ਤੁਹਾਡਾ Grow ਸਹਾਇਕ ਹਾਂ। ਮੈਂ ਕਿਸਾਨ ਤੇ ਖੇਤ ਲੱਭ ਸਕਦਾ ਹਾਂ, ਫ਼ਾਰਮ ਭਰ ਸਕਦਾ ਹਾਂ ਅਤੇ ਅਲਰਟ ਦਰਜ ਕਰ ਸਕਦਾ ਹਾਂ।','greeting_return':'ਦੱਸੋ, ਮੈਂ ਕੀ ਮਦਦ ਕਰਾਂ?','listening':'ਸੁਣ ਰਿਹਾ ਹਾਂ…','not_understood':'ਮਾਫ਼ ਕਰਨਾ, ਸਮਝ ਨਹੀਂ ਆਇਆ। ਦੁਬਾਰਾ ਬੋਲੋ।','opening':'{screen} ਖੋਲ੍ਹ ਰਿਹਾ ਹਾਂ।','cancelled':'ਠੀਕ ਹੈ, ਰੱਦ ਕਰ ਦਿੱਤਾ।','form_intro':'{form} ਦੀ ਜਾਣਕਾਰੀ ਕਿਸੇ ਵੀ ਕ੍ਰਮ ਵਿੱਚ ਬੋਲੋ। ਮੈਂ ਭਰ ਕੇ ਦੱਸਾਂਗਾ ਕੀ ਬਾਕੀ ਹੈ।','filled':'ਭਰ ਦਿੱਤਾ: {list}।','check':'ਕਿਰਪਾ ਕਰਕੇ {field} ਜਾਂਚੋ, ਮੈਂ ਸੁਣਿਆ: {value}।','left':'ਹਾਲੇ ਬਾਕੀ: {list}।','all_done':'ਸਾਰੀ ਲੋੜੀਂਦੀ ਜਾਣਕਾਰੀ ਭਰ ਗਈ ਹੈ। ਤਿਆਰ ਹੋ ਤਾਂ "ਜਮ੍ਹਾਂ ਕਰੋ" ਬੋਲੋ।','confirm_submit':'ਕੀ ਮੈਂ ਜਮ੍ਹਾਂ ਕਰ ਦਿਆਂ?','submitted':'ਸਫ਼ਲਤਾਪੂਰਵਕ ਸੇਵ ਹੋ ਗਿਆ।','photos':'ਫ਼ੋਟੋਆਂ ਸਕਰੀਨ ਤੇ ਖਿੱਚਣੀਆਂ ਪੈਣਗੀਆਂ।','pack_ready':'ਪੰਜਾਬੀ ਤਿਆਰ ਹੈ। ਬੋਲੋ, ਮੈਂ ਸੁਣ ਰਿਹਾ ਹਾਂ।','found_n':'ਮੈਨੂੰ {n} ਨਤੀਜੇ ਮਿਲੇ।','no_match':'{query} ਨਹੀਂ ਮਿਲਿਆ।','done':'ਹੋ ਗਿਆ।'},
 'bn': {'greeting_first':'নমস্কার! আমি আপনার Grow সহকারী। আমি কৃষক ও জমি খুঁজে দিতে, ফর্ম পূরণ করতে এবং সতর্কতা নথিভুক্ত করতে পারি।','greeting_return':'বলুন, কীভাবে সাহায্য করব?','listening':'শুনছি…','not_understood':'দুঃখিত, বুঝতে পারিনি। আবার বলুন।','opening':'{screen} খুলছি।','cancelled':'ঠিক আছে, বাতিল করলাম।','form_intro':'{form} এর তথ্য যেকোনো ক্রমে বলুন। আমি পূরণ করে বাকিটা জানাব।','filled':'পূরণ করেছি: {list}।','check':'অনুগ্রহ করে {field} দেখে নিন, আমি শুনেছি: {value}।','left':'এখনও বাকি: {list}।','all_done':'সব প্রয়োজনীয় তথ্য পূরণ হয়েছে। প্রস্তুত হলে "জমা দাও" বলুন।','confirm_submit':'জমা দেব?','submitted':'সফলভাবে সেভ হয়েছে।','photos':'ছবি স্ক্রিনে তুলতে হবে।','pack_ready':'বাংলা প্রস্তুত। বলুন, আমি শুনছি।','found_n':'{n}টি ফলাফল পেয়েছি।','no_match':'{query} পাওয়া যায়নি।','done':'হয়ে গেছে।'},
 'gu': {'greeting_first':'નમસ્તે! હું તમારો Grow સહાયક છું. હું ખેડૂતો અને ખેતરો શોધી શકું છું, ફોર્મ ભરી શકું છું અને ચેતવણી નોંધી શકું છું.','greeting_return':'કહો, હું કેવી રીતે મદદ કરું?','listening':'સાંભળી રહ્યો છું…','not_understood':'માફ કરશો, સમજાયું નહીં. ફરી બોલો.','opening':'{screen} ખોલી રહ્યો છું.','cancelled':'ઠીક છે, રદ કર્યું.','form_intro':'{form} ની વિગતો કોઈપણ ક્રમમાં બોલો. હું ભરીને બાકી શું છે તે કહીશ.','filled':'ભરી દીધું: {list}.','check':'કૃપા કરીને {field} તપાસો, મેં સાંભળ્યું: {value}.','left':'હજુ બાકી: {list}.','all_done':'બધી જરૂરી વિગતો ભરાઈ ગઈ છે. તૈયાર હો ત્યારે "સબમિટ કરો" બોલો.','confirm_submit':'સબમિટ કરું?','submitted':'સફળતાપૂર્વક સેવ થયું.','photos':'ફોટા સ્ક્રીન પર લેવા પડશે.','pack_ready':'ગુજરાતી તૈયાર છે. બોલો, હું સાંભળું છું.','found_n':'મને {n} પરિણામ મળ્યા.','no_match':'{query} મળ્યું નહીં.','done':'થઈ ગયું.'},
 'es': {'greeting_first':'¡Hola! Soy tu asistente de Grow. Puedo buscar agricultores y parcelas, llenar formularios, levantar alertas y responder preguntas sobre tus campos.','greeting_return':'¿En qué te ayudo?','listening':'Escuchando…','not_understood':'Perdón, no entendí. ¿Puedes repetirlo?','opening':'Abriendo {screen}.','cancelled':'Listo, cancelado.','form_intro':'Dime los datos de {form} en cualquier orden. Los lleno y te digo qué falta.','filled':'Completé: {list}.','check':'Revisa {field}: escuché {value}.','left':'Falta: {list}.','all_done':'Todos los datos obligatorios están completos. Di "enviar" cuando estés listo.','confirm_submit':'¿Lo envío?','submitted':'Guardado correctamente.','photos':'Las fotos se toman en la pantalla. Toca Tomar fotos.','pack_ready':'Español listo. Adelante, te escucho.','found_n':'Encontré {n} resultados.','no_match':'No encontré {query}.','done':'Hecho.'},
 'fr': {'greeting_first':'Bonjour ! Je suis votre assistant Grow. Je peux trouver des agriculteurs et des parcelles, remplir des formulaires, signaler des alertes et répondre à vos questions.','greeting_return':'Comment puis-je vous aider ?','listening':'J’écoute…','not_understood':'Désolé, je n’ai pas compris. Pouvez-vous répéter ?','opening':'J’ouvre {screen}.','cancelled':'D’accord, annulé.','form_intro':'Donnez-moi les informations de {form} dans n’importe quel ordre. Je remplis et je vous dis ce qui manque.','filled':'Rempli : {list}.','check':'Vérifiez {field} : j’ai entendu {value}.','left':'Il reste : {list}.','all_done':'Tous les champs obligatoires sont remplis. Dites « envoyer » quand vous êtes prêt.','confirm_submit':'Je l’envoie ?','submitted':'Enregistré avec succès.','photos':'Les photos se prennent à l’écran.','pack_ready':'Le français est prêt. Allez-y, je vous écoute.','found_n':'J’ai trouvé {n} résultats.','no_match':'Je n’ai pas trouvé {query}.','done':'C’est fait.'},
 'de': {'greeting_first':'Hallo! Ich bin Ihr Grow-Assistent. Ich finde Landwirte und Felder, fülle Formulare aus, melde Warnungen und beantworte Fragen zu Ihren Flächen.','greeting_return':'Wie kann ich helfen?','listening':'Ich höre zu…','not_understood':'Entschuldigung, das habe ich nicht verstanden. Bitte wiederholen.','opening':'Ich öffne {screen}.','cancelled':'Okay, abgebrochen.','form_intro':'Nennen Sie die Angaben für {form} in beliebiger Reihenfolge. Ich fülle sie aus und sage, was fehlt.','filled':'Ausgefüllt: {list}.','check':'Bitte prüfen Sie {field}: Ich habe {value} gehört.','left':'Es fehlt noch: {list}.','all_done':'Alle Pflichtfelder sind ausgefüllt. Sagen Sie „absenden“, wenn Sie bereit sind.','confirm_submit':'Soll ich absenden?','submitted':'Erfolgreich gespeichert.','photos':'Fotos werden auf dem Bildschirm aufgenommen.','pack_ready':'Deutsch ist bereit. Ich höre zu.','found_n':'Ich habe {n} Treffer gefunden.','no_match':'{query} wurde nicht gefunden.','done':'Erledigt.'},
}
LABELS = {
 'hi': {'farmerName':'किसान का नाम','mobile':'मोबाइल नंबर','project':'प्रोजेक्ट','formattedAddress':'पता','village':'गांव','belongsTo':'किसान','soilType':'मिट्टी का प्रकार','irrigationType':'सिंचाई का प्रकार','declaredArea':'क्षेत्रफल','affectedArea':'प्रभावित क्षेत्र','harvestLoss':'फसल नुकसान','photos':'फ़ोटो'},
 'ta': {'farmerName':'விவசாயி பெயர்','mobile':'மொபைல் எண்','project':'திட்டம்','formattedAddress':'முகவரி','village':'கிராமம்','belongsTo':'விவசாயி','soilType':'மண் வகை','irrigationType':'பாசன வகை','declaredArea':'பரப்பளவு','affectedArea':'பாதிக்கப்பட்ட பரப்பு','harvestLoss':'அறுவடை இழப்பு','photos':'புகைப்படங்கள்'},
 'te': {'farmerName':'రైతు పేరు','mobile':'మొబైల్ నంబర్','project':'ప్రాజెక్ట్','formattedAddress':'చిరునామా','village':'గ్రామం','belongsTo':'రైతు','soilType':'నేల రకం','irrigationType':'నీటిపారుదల రకం','declaredArea':'విస్తీర్ణం','affectedArea':'ప్రభావిత విస్తీర్ణం','harvestLoss':'పంట నష్టం','photos':'ఫోటోలు'},
 'kn': {'farmerName':'ರೈತರ ಹೆಸರು','mobile':'ಮೊಬೈಲ್ ಸಂಖ್ಯೆ','project':'ಯೋಜನೆ','formattedAddress':'ವಿಳಾಸ','village':'ಗ್ರಾಮ','belongsTo':'ರೈತ','soilType':'ಮಣ್ಣಿನ ಪ್ರಕಾರ','irrigationType':'ನೀರಾವರಿ ಪ್ರಕಾರ','declaredArea':'ವಿಸ್ತೀರ್ಣ','affectedArea':'ಬಾಧಿತ ವಿಸ್ತೀರ್ಣ','harvestLoss':'ಬೆಳೆ ನಷ್ಟ','photos':'ಫೋಟೋಗಳು'},
 'ml': {'farmerName':'കർഷകന്റെ പേര്','mobile':'മൊബൈൽ നമ്പർ','project':'പദ്ധതി','formattedAddress':'വിലാസം','village':'ഗ്രാമം','belongsTo':'കർഷകൻ','soilType':'മണ്ണിന്റെ തരം','irrigationType':'ജലസേചന തരം','declaredArea':'വിസ്തീർണ്ണം','affectedArea':'ബാധിച്ച വിസ്തീർണ്ണം','harvestLoss':'വിളനഷ്ടം','photos':'ഫോട്ടോകൾ'},
 'pa': {'farmerName':'ਕਿਸਾਨ ਦਾ ਨਾਮ','mobile':'ਮੋਬਾਈਲ ਨੰਬਰ','project':'ਪ੍ਰੋਜੈਕਟ','formattedAddress':'ਪਤਾ','village':'ਪਿੰਡ','belongsTo':'ਕਿਸਾਨ','soilType':'ਮਿੱਟੀ ਦੀ ਕਿਸਮ','irrigationType':'ਸਿੰਚਾਈ ਦੀ ਕਿਸਮ','declaredArea':'ਰਕਬਾ','affectedArea':'ਪ੍ਰਭਾਵਿਤ ਰਕਬਾ','harvestLoss':'ਫ਼ਸਲ ਨੁਕਸਾਨ','photos':'ਫ਼ੋਟੋਆਂ'},
 'bn': {'farmerName':'কৃষকের নাম','mobile':'মোবাইল নম্বর','project':'প্রকল্প','formattedAddress':'ঠিকানা','village':'গ্রাম','belongsTo':'কৃষক','soilType':'মাটির ধরন','irrigationType':'সেচের ধরন','declaredArea':'আয়তন','affectedArea':'ক্ষতিগ্রস্ত এলাকা','harvestLoss':'ফসলের ক্ষতি','photos':'ছবি'},
 'gu': {'farmerName':'ખેડૂતનું નામ','mobile':'મોબાઇલ નંબર','project':'પ્રોજેક્ટ','formattedAddress':'સરનામું','village':'ગામ','belongsTo':'ખેડૂત','soilType':'માટીનો પ્રકાર','irrigationType':'સિંચાઈનો પ્રકાર','declaredArea':'વિસ્તાર','affectedArea':'અસરગ્રસ્ત વિસ્તાર','harvestLoss':'પાક નુકસાન','photos':'ફોટા'},
 'es': {'farmerName':'nombre del agricultor','mobile':'número de móvil','project':'proyecto','formattedAddress':'dirección','village':'pueblo','belongsTo':'agricultor','soilType':'tipo de suelo','irrigationType':'tipo de riego','declaredArea':'área declarada','affectedArea':'área afectada','harvestLoss':'pérdida de cosecha','photos':'fotos'},
 'fr': {'farmerName':'nom de l’agriculteur','mobile':'numéro de portable','project':'projet','formattedAddress':'adresse','village':'village','belongsTo':'agriculteur','soilType':'type de sol','irrigationType':'type d’irrigation','declaredArea':'surface déclarée','affectedArea':'surface touchée','harvestLoss':'perte de récolte','photos':'photos'},
 'de': {'farmerName':'Name des Landwirts','mobile':'Handynummer','project':'Projekt','formattedAddress':'Adresse','village':'Dorf','belongsTo':'Landwirt','soilType':'Bodenart','irrigationType':'Bewässerungsart','declaredArea':'angegebene Fläche','affectedArea':'betroffene Fläche','harvestLoss':'Ernteverlust','photos':'Fotos'},
}
EXTRA = {'hi': {
  # English words as a Hindi recogniser spells them (Hinglish in Devanagari)
  'farmers': ['फार्मर्स','किसानों'], 'tell me': ['बताओ','बताइए','बता दो'], 'search': ['सर्च करो','सर्च'], 'add': ['ऐड करो','एड करो','ऐड','एड'],
  'open': ['ओपन करो','ओपन'], 'submit': ['सबमिट करो','सेव कर दो'], 'fill': ['भर दो','भरो','फिल करो'], 'clear': ['हटा दो','क्लियर करो'],
  'change': ['बदल दो','चेंज करो'], 'sort': ['सॉर्ट करो','सॉर्ट'], 'filter': ['फ़िल्टर करो','फिल्टर करो','फ़िल्टर','फिल्टर'],
  'crop health': ['क्रॉप हेल्थ','फसल स्वास्थ्य','फसल की सेहत','फसल की हालत'], 'crop': ['फसल','क्रॉप'], 'health': ['हेल्थ'],
  'farmer': ['फार्मर'], 'asset': ['एसेट','असेट','खेत'], 'plot': ['प्लॉट','प्लाट'], 'task': ['टास्क'],
  'mobile': ['मोबाइल'], 'number': ['नंबर'], 'phone': ['फोन','फ़ोन'], 'page': ['पेज'], 'screen': ['स्क्रीन'],
  'irrigation type': ['इरिगेशन टाइप'], 'soil type': ['सॉइल टाइप'], 'area': ['एरिया','क्षेत्र','क्षेत्रफल'], 'acre': ['एकड़','एकर'],
  'alert': ['अलर्ट'], 'alerts': ['अलर्ट्स'], 'weather': ['वेदर','मौसम'], 'yield': ['यील्ड','उपज','पैदावार'], 'advisory': ['एडवाइजरी','सलाह'],
  'sowing date': ['बुवाई की तारीख','सोइंग डेट'], 'date': ['तारीख','डेट'], 'photos': ['फोटो','फ़ोटो','तस्वीर'], 'new': ['नया','नई','नए'],
  'percent': ['परसेंट','प्रतिशत'], 'comments': ['कमेंट','टिप्पणी'], 'disease': ['बीमारी','रोग'], 'pest': ['कीट','कीड़े'],
  '': ['करो','करें','कीजिए','कर दो','वाला','वाली','का','की','के','को','है','हैं','मुझे','ज़रा'],
}}
for code, extra in EXTRA.items():
    for eng, forms in extra.items():
        LEX[code].setdefault(eng, [])
        LEX[code][eng] = LEX[code][eng] + [f for f in forms if f not in LEX[code][eng]]
VERB_FINAL = {'hi','ta','te','kn','ml','pa','bn','gu'}
for code in LEX:
    lex = {}
    for eng, forms in LEX[code].items():
        for f in forms:
            lex[f.lower()] = eng
    pack = {
      'code': code, 'version': 1, 'verbFinal': code in VERB_FINAL,
      'asrModel': {'engine': 'sherpa-onnx-streaming', 'url': f'https://cdn.cropin.example/voice/asr/{code}/v1/model.tar.bz2', 'sizeMb': 30},
      'lexicon': lex, 'prompts': P[code], 'labels': LABELS[code],
    }
    with open(f'{out}/{code}.json','w',encoding='utf-8') as fh:
        json.dump(pack, fh, ensure_ascii=False, indent=1)
print('ok', len(LEX))
