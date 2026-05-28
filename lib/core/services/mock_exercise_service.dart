import '../../shared/models/exercise_model.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class PresetWorkout {
  final String id;
  final String name;
  final String description;
  final String location; // 'Ev', 'Spor Salonu'
  final String focus;
  final int durationMinutes;
  final List<String> exerciseIds;

  PresetWorkout({
    required this.id,
    required this.name,
    required this.description,
    required this.location,
    required this.focus,
    required this.durationMinutes,
    required this.exerciseIds,
  });
}

class MockExerciseService {
  // Backend hazır olana kadar kullanacağımız sahte veri tabanı (Mock Data)
  static final List<ExerciseModel> _allExercises = [
    // --- GÖĞÜS ---
    ExerciseModel(
      id: 'e1',
      name: 'Bench Press',
      targetMuscle: 'Göğüs',
      difficulty: 'Orta',
      pointsAwarded: 30,
      description: 'Sırt üstü yatarak barı göğüs hizasına indirip kontrollü bir şekilde yukarı itme hareketi. Göğüs (Pektoral) kaslarını birincil, omuz ve arka kollarınızı ikincil olarak çalıştırır.',
      location: 'Spor Salonu',
      steps: [
        'Düz sehpaya uzanın ve ayaklarınızı yere sağlam basın.',
        'Barı omuz genişliğinden biraz daha geniş olacak şekilde kavrayın.',
        'Barı göğsünüzün ortasına doğru yavaşça indirin ve nefes alın.',
        'Göğüs kaslarınızı sıkarak barı yukarıya doğru itin ve nefes verin.'
      ],
    ),
    ExerciseModel(
      id: 'e2',
      name: 'Şınav (Push Up)',
      targetMuscle: 'Göğüs',
      difficulty: 'Başlangıç',
      pointsAwarded: 15,
      description: 'Vücut düz bir eksendeyken kollar yardımıyla gövdeyi yere yaklaştırıp tekrar kaldırma. Her yerde yapılabilen, ekipmansız göğüs, omuz ve karın stabilizasyonu sağlayan temel bir harekettir.',
      location: 'Ev',
      steps: [
        'Plank pozisyonu alın, ellerinizi omuz hizasından biraz daha geniş yerleştirin.',
        'Vücudunuzu başınızdan topuklarınıza kadar düz bir çizgi halinde tutun.',
        'Dirseklerinizi bükerek göğsünüzü yere yaklaştırın.',
        'Göğüs ve kol gücünüzle başlangıç pozisyonuna geri yükselin.'
      ],
    ),
    ExerciseModel(
      id: 'e16',
      name: 'Göğüs Dips',
      targetMuscle: 'Göğüs',
      difficulty: 'İleri',
      pointsAwarded: 35,
      description: 'Paralel barlarda gövdeyi öne eğerek alçalma ve kollar yardımıyla yükselme hareketi. Alt göğüs liflerini ve arka kolları son derece yoğun şekilde çalıştırır.',
      location: 'Spor Salonu',
      steps: [
        'Dips barına tutunarak kollarınızı kilitleyin ve vücudunuzu havada tutun.',
        'Üst gövdenizi yaklaşık 15 derece öne doğru eğin.',
        'Dirseklerinizi dışa bükerek kontrollü bir şekilde alçalın.',
        'Göğüs kaslarınızı sıkarak kendinizi yukarı itin ve başlangıç pozisyonuna dönün.'
      ],
    ),
    ExerciseModel(
      id: 'e17',
      name: 'Cable Crossover',
      targetMuscle: 'Göğüs',
      difficulty: 'Orta',
      pointsAwarded: 30,
      description: 'Kablolu istasyonda kolları önde birleştirerek göğsü sıkıştırma hareketi. Göğüs kaslarındaki kasılmayı maksimize etmek ve iç göğüs detaylarını ortaya çıkarmak için mükemmeldir.',
      location: 'Spor Salonu',
      steps: [
        'Kabloları üst makaralara ayarlayın, tutamakları kavrayıp bir adım öne çıkın.',
        'Gövdenizi hafifçe öne eğin, kollarınızı hafif bükülü olarak yanlara açın.',
        'Kolları geniş bir yay çizerek önünüzde birleştirin ve göğsünüzü sıkın.',
        'Yavaşça ve direnç göstererek kollarınızı başlangıç pozisyonuna açın.'
      ],
    ),
    ExerciseModel(
      id: 'e18',
      name: 'Dumbbell Chest Fly',
      targetMuscle: 'Göğüs',
      difficulty: 'Başlangıç',
      pointsAwarded: 20,
      description: 'Sehpa üzerinde dambıllarla kolları yanlara açıp kapama hareketi. Göğüs kaslarını esneterek liflerin büyümesini ve dış göğüs hattının şekillenmesini destekler.',
      location: 'Spor Salonu',
      steps: [
        'Düz sehpaya uzanın, dambılları avuç içleriniz birbirine bakacak şekilde yukarıda tutun.',
        'Dirseklerinizi hafif bükerek dambılları kontrollüce yanlara doğru açın.',
        'Göğüs kaslarınızda gerilmeyi hissettiğinizde durun.',
        'Göğüs kaslarınızı sıkarak dambılları tekrar yukarıda birleştirin.'
      ],
    ),
    ExerciseModel(
      id: 'e19',
      name: 'Diamond Push Up',
      targetMuscle: 'Göğüs',
      difficulty: 'Orta',
      pointsAwarded: 25,
      description: 'Ellerin göğüs altında birleştirilerek yapıldığı şınav varyasyonu. İç göğüs çizgisini belirginleştirir ve arka kol (Triceps) kaslarını izole olarak son derece güçlü çalıştırır.',
      location: 'Ev',
      steps: [
        'Şınav pozisyonu alın, ellerinizi göğsünüzün altında elmas (üçgen) oluşturacak şekilde birleştirin.',
        'Vücudunuzu düz tutarak göğsünüzü ellerinize doğru yaklaştırın.',
        'Tepe noktasında arka kollarınızı iyice sıkıştırarak kendinizi yukarı itin.'
      ],
    ),

    // --- SIRT ---
    ExerciseModel(
      id: 'e4',
      name: 'Pull Up (Barfiks)',
      targetMuscle: 'Sırt',
      difficulty: 'İleri',
      pointsAwarded: 40,
      description: 'Bara asılı pozisyondayken gövdeyi yukarı çekme hareketi. Sırt genişliğini (Kanat) arttırmak ve V şeklinde bir vücut formu elde etmek için en etkili temel vücut ağırlığı hareketidir.',
      location: 'Her İkisi',
      steps: [
        'Barfiks barını omuz genişliğinden daha geniş olacak şekilde üstten kavrayın.',
        'Kendinizi yukarı çekerken kürek kemiklerinizi birbirine yaklaştırın.',
        'Çeneniz bar hizasını geçene kadar vücudunuzu yukarı çekin.',
        'Yavaş ve kontrollü bir şekilde başlangıç pozisyonuna geri sarkın.'
      ],
    ),
    ExerciseModel(
      id: 'e14',
      name: 'Lat Pulldown',
      targetMuscle: 'Sırt',
      difficulty: 'Başlangıç',
      pointsAwarded: 25,
      description: 'Sırt makinesinde barı üst göğse doğru çekme hareketi. Kanat (Latissimus Dorsi) kaslarını makine desteğiyle izole ederek sırt genişliğini güvenle geliştirir.',
      location: 'Spor Salonu',
      steps: [
        'Makineye oturun, diz pedlerini ayarlayın ve barı geniş açıyla kavrayın.',
        'Gövdenizi hafifçe geriye eğin, barı üst göğsünüze doğru çekin.',
        'Çekiş esnasında dirseklerinizi geriye ve aşağıya yönlendirin.',
        'Kontrollü bir şekilde barın yukarı kalkmasına izin verin.'
      ],
    ),
    ExerciseModel(
      id: 'e15',
      name: 'Barbell Row',
      targetMuscle: 'Sırt',
      difficulty: 'Orta',
      pointsAwarded: 35,
      description: 'Öne eğik pozisyonda barı karına çekme hareketi. Sırtın kalınlığını, detaylarını ve omurga çevresindeki postür kaslarını güçlendiren temel bir serbest ağırlık egzersizidir.',
      location: 'Spor Salonu',
      steps: [
        'Ayaklar omuz genişliğinde, dizleri hafif bükerek gövdenizi 45 derece öne eğin.',
        'Sırtınızı düz ve başınızı omurga hizasında tutun.',
        'Barı karın boşluğunuza doğru çekin ve kürek kemiklerinizi arkada sıkıştırın.',
        'Barı yavaşça aşağıya, başlangıç pozisyonuna indirin.'
      ],
    ),
    ExerciseModel(
      id: 'e20',
      name: 'Deadlift',
      targetMuscle: 'Sırt',
      difficulty: 'İleri',
      pointsAwarded: 45,
      description: 'Yerdeki ağırlık barını dik pozisyona gelene kadar kaldırma hareketi. Tüm vücut zincirini, özellikle alt sırt, bel, kalça ve arka bacakları çalıştıran en güçlü bileşik egzersizdir.',
      location: 'Spor Salonu',
      steps: [
        'Barın arkasına geçin, ayaklarınızı barın ortasına hizalayın ve çömelin.',
        'Sırtınızı tamamen düz tutarak barı omuz genişliğinde kavrayın.',
        'Ayaklarınızla yeri iterek, sırt ve kalça gücüyle barı yukarı kaldırın.',
        'Dik pozisyona geldiğinizde kalçanızı sıkın, ardından kontrollüce barı yere indirin.'
      ],
    ),
    ExerciseModel(
      id: 'e21',
      name: 'Dumbbell Row',
      targetMuscle: 'Sırt',
      difficulty: 'Başlangıç',
      pointsAwarded: 20,
      description: 'Sehpadan destek alarak tek kolla dambılı yukarı çekme hareketi. Sırt kaslarını tek taraflı çalıştırarak kas dengesizliklerini giderir ve kanatları kalınlaştırır.',
      location: 'Her İkisi',
      steps: [
        'Bir dizinizi ve aynı taraftaki elinizi sehpaya koyarak sırtınızı paralel tutun.',
        'Diğer elinizdeki dambılı dirseğinizi yukarı çekerek kaburganıza doğru çekin.',
        'Çekiş esnasında kürek kemiğinizi sıkarak sırtınızı aktif hale getirin.',
        'Dambılı kontrollü şekilde aşağı indirin ve kolunuzu esnetin.'
      ],
    ),
    ExerciseModel(
      id: 'e22',
      name: 'Superman Hareketi',
      targetMuscle: 'Sırt',
      difficulty: 'Başlangıç',
      pointsAwarded: 15,
      description: 'Yüzüstü yatarken kol ve bacakları yukarı kaldırma hareketi. Ekipmansız olarak evde omurga sağlığını korumak, bel kaslarını (Erektör Spina) ve kalçayı güçlendirmek için harikadır.',
      location: 'Ev',
      steps: [
        'Yüzüstü yere uzanın, kollarınızı ileriye uzatın ve bacaklarınızı düz tutun.',
        'Kollarınızı, göğsünüzü ve bacaklarınızı aynı anda yerden yukarı kaldırın.',
        'Tepe noktasında sırt ve bel kaslarınızı 2 saniye boyunca sıkın.',
        'Yavaşça ve gevşemeden vücudunuzu başlangıç pozisyonuna indirin.'
      ],
    ),

    // --- OMUZ ---
    ExerciseModel(
      id: 'e7',
      name: 'Military Press',
      targetMuscle: 'Omuz',
      difficulty: 'Orta',
      pointsAwarded: 35,
      description: 'Ağırlığı baş üzerine doğru itme hareketi. Omuz başlarını (ön ve yan deltoid) kalınlaştıran ve genel üst vücut gücünü arttıran en temel omuz egzersizidir.',
      location: 'Spor Salonu',
      steps: [
        'Barı omuz yüksekliğinde kavrayın ve göğsünüzün üstünde konumlandırın.',
        'Karın ve kalça kaslarınızı sıkarak vücudunuzu sabitleyin.',
        'Barı başınızın üzerine doğru, kollarınız kilitlenene dek kontrollü itin.',
        'Barı yavaşça köprücük kemiği hizasına doğru geri indirin.'
      ],
    ),
    ExerciseModel(
      id: 'e8',
      name: 'Lateral Raise',
      targetMuscle: 'Omuz',
      difficulty: 'Başlangıç',
      pointsAwarded: 20,
      description: 'Kolları dambıllarla yana açma hareketi. Omuzların dışa doğru genişlemesini sağlayarak geniş ve atletik bir V-vücut görünümü (3D omuzlar) kazandırır.',
      location: 'Her İkisi',
      steps: [
        'Ayakta dik durun, dambılları yanlarınızda tutun.',
        'Dirseklerinizi hafif bükülü tutarak kolları yanlara doğru kaldırın.',
        'Omuz hizasına (paralel konuma) geldiğinizde omuz başlarınızı sıkın.',
        'Dambılları yavaşça ve yerçekimine direnerek başlangıç seviyesine indirin.'
      ],
    ),
    ExerciseModel(
      id: 'e23',
      name: 'Dumbbell Front Raise',
      targetMuscle: 'Omuz',
      difficulty: 'Başlangıç',
      pointsAwarded: 20,
      description: 'Kolları dambıllarla öne kaldırma hareketi. Ön omuz (Anterior Deltoid) kaslarını izole ederek omuz kuşağının ön profilini şekillendirir.',
      location: 'Her İkisi',
      steps: [
        'Ayakta dik durun, dambılları avuç içleriniz bacaklarınıza bakacak şekilde tutun.',
        'Kollarınızı düz tutarak ağırlığı omuz hizasına gelene kadar öne kaldırın.',
        'Kontrollü bir şekilde dambılları başlangıç pozisyonuna indirin.',
        'Hareketi vücudunuzu sallamadan, sadece omuz gücünüzle yapın.'
      ],
    ),
    ExerciseModel(
      id: 'e24',
      name: 'Face Pull',
      targetMuscle: 'Omuz',
      difficulty: 'Başlangıç',
      pointsAwarded: 20,
      description: 'Kablolu istasyonda halatı yüze doğru çekme hareketi. Arka omuzları (Posterior Deltoid) ve üst sırtı çalıştırarak yuvarlak omuz görünümü sağlar ve postürü düzeltir.',
      location: 'Spor Salonu',
      steps: [
        'Kablo istasyonunu üst seviyeye ayarlayın ve halatı takın.',
        'Geriye doğru bir adım atın, kollarınızı uzatıp halatı kavrayın.',
        'Halatı alnınıza doğru çekerek ellerinizi kulak hizanıza getirin ve dışa açın.',
        'Kürek kemiklerinizi iyice sıkıştırıp yavaşça kolları ileri uzatın.'
      ],
    ),
    ExerciseModel(
      id: 'e25',
      name: 'Pike Push Up',
      targetMuscle: 'Omuz',
      difficulty: 'Orta',
      pointsAwarded: 30,
      description: 'Kalça yukarıdayken yapılan şınav varyasyonu. Ev ortamında omuz kaslarını (Deltoid) kendi vücut ağırlığınızla güçlendirmek için en etkili egzersizdir.',
      location: 'Ev',
      steps: [
        'Şınav pozisyonu alın, kalçanızı yukarı kaldırıp vücudunuzla ters V şekli yapın.',
        'Topuklarınızı hafif kaldırın ve bakışlarınızı ayaklarınıza yönlendirin.',
        'Başınızı ellerinizin 15-20 cm önündeki bir noktaya doğru kontrollü indirin.',
        'Omuz gücünüzle yeri iterek başlangıç pozisyonuna yükselin.'
      ],
    ),

    // --- KOL ---
    ExerciseModel(
      id: 'e9',
      name: 'Dumbbell Bicep Curl',
      targetMuscle: 'Kol',
      difficulty: 'Başlangıç',
      pointsAwarded: 20,
      description: 'Dambılları dirsekleri bükerek yukarı kaldırma hareketi. Ön kol (Biceps) kaslarının hacmini arttırmak ve kollara şekil vermek için en popüler izole egzersizdir.',
      location: 'Her İkisi',
      steps: [
        'Dik durun, dambılları avuç içleriniz birbirine bakacak şekilde tutun.',
        'Dambılları yukarı kaldırırken bileklerinizi döndürerek avuç içlerini yukarı çevirin.',
        'Dirseklerinizi vücudunuza sabit tutun ve tepe noktasında bicepslerinizi sıkın.',
        'Dambılları yavaşça ve kontrollü şekilde aşağı başlangıç konumuna indirin.'
      ],
    ),
    ExerciseModel(
      id: 'e10',
      name: 'Triceps Pushdown',
      targetMuscle: 'Kol',
      difficulty: 'Başlangıç',
      pointsAwarded: 20,
      description: 'Kablo istasyonunda halat yardımıyla kolları aşağı itme hareketi. Arka kol (Triceps) kaslarını tamamen izole ederek kolların arkadan büyük ve dolgun görünmesini sağlar.',
      location: 'Spor Salonu',
      steps: [
        'Kablo makinesine halatı bağlayıp dirseklerinizi 90 derece bükerek kavrayın.',
        'Dirseklerinizi gövdenizin yanlarına sıkıca sabitleyin.',
        'Halatı aşağı doğru, kollarınız tamamen kilitlenene kadar itin.',
        'Hareketin sonunda halat uçlarını dışa açarak kontrollü yukarı bırakın.'
      ],
    ),
    ExerciseModel(
      id: 'e26',
      name: 'Hammer Curl',
      targetMuscle: 'Kol',
      difficulty: 'Başlangıç',
      pointsAwarded: 20,
      description: 'Dambılları avuç içleri birbirine bakacak şekilde bükme hareketi. Ön kolun dış kısmını (Brachialis ve Brachioradialis) kalınlaştırarak kolların yan profilini doldurur.',
      location: 'Her İkisi',
      steps: [
        'Ayakta dik durun, dambılları avuç içleriniz birbirine bakacak şekilde kavrayın.',
        'Dirseklerinizi oynatmadan dambılları omuz hizanıza doğru bükün.',
        'Tepe noktasında kasılmayı hissedin ve ağırlığı yavaşça indirin.'
      ],
    ),
    ExerciseModel(
      id: 'e27',
      name: 'Bench Dips',
      targetMuscle: 'Kol',
      difficulty: 'Başlangıç',
      pointsAwarded: 15,
      description: 'Sandalye veya sehpa desteğiyle kalçayı aşağı indirip kaldırma hareketi. Ev ortamında hiçbir spor aleti olmadan arka kollarınızı şekillendirip güçlendirmek için mükemmeldir.',
      location: 'Ev',
      steps: [
        'Ellerinizi arkanızdaki bir sehpa veya sandalyenin kenarına yerleştirin.',
        'Ayaklarınızı ileri uzatın, dizleri hafif bükerek kalçanızı boşluğa alın.',
        'Dirseklerinizi bükerek kalçanızı yere doğru kontrollü bir şekilde indirin.',
        'Arka kol kaslarınızı sıkarak kendinizi tekrar yukarı itin.'
      ],
    ),
    ExerciseModel(
      id: 'e28',
      name: 'Barbell Bicep Curl',
      targetMuscle: 'Kol',
      difficulty: 'Başlangıç',
      pointsAwarded: 25,
      description: 'Bar yardımıyla kolları yukarı bükme hareketi. Biceps kaslarına yüksek ağırlık yükleyerek kolların genel kütlesini ve gücünü arttırır.',
      location: 'Spor Salonu',
      steps: [
        'Barı avuç içleriniz karşıya bakacak şekilde omuz genişliğinde kavrayın.',
        'Gövdenizi sallamadan, barı göğsünüze doğru bükün.',
        'Dirsekleri sabit tutarak tepe noktasında biceps kaslarınızı iyice sıkın.',
        'Barı kontrollü ve yavaş bir şekilde aşağı indirin.'
      ],
    ),
    ExerciseModel(
      id: 'e29',
      name: 'Overhead Triceps Extension',
      targetMuscle: 'Kol',
      difficulty: 'Başlangıç',
      pointsAwarded: 20,
      description: 'Ağırlığı baş arkasından yukarıya doğru uzatma hareketi. Arka kolun uzun başını (Long Head) esneterek çalıştırır ve arka kol gelişimini tamamlar.',
      location: 'Her İkisi',
      steps: [
        'Dambılı iki elinizle kavrayıp başınızın üzerine kaldırın.',
        'Dirseklerinizi kulaklarınıza yakın tutarak dambılı başınızın arkasına indirin.',
        'Arka kol kaslarınızı sıkarak ağırlığı tekrar başınızın üzerine doğru itin.',
        'Hareket boyunca dirseklerinizi dışa doğru çok fazla açmamaya çalışın.'
      ],
    ),

    // --- BACAK ---
    ExerciseModel(
      id: 'e3',
      name: 'Barbell Squat',
      targetMuscle: 'Bacak',
      difficulty: 'Orta',
      pointsAwarded: 35,
      description: 'Bar omuzlardayken çömelip kalkma hareketi. Alt vücudun (ön bacak, arka bacak, kalça) temel gücünü inşa eden ve büyüme hormonu salgılatan kral egzersizdir.',
      location: 'Spor Salonu',
      steps: [
        'Barı omuzlarınıza (trapezlerinize) yerleştirin ve sehpadan alın.',
        'Ayaklarınızı omuz genişliğinde açın, sırtınızı tamamen düz tutun.',
        'Kalçanızı geriye doğru itip dizleri bükerek çömelin (sanki bir sandalyeye oturur gibi).',
        'Uyluk kemikleriniz yere paralel olunca topuklarınızla yeri iterek dikleşin.'
      ],
    ),
    ExerciseModel(
      id: 'e11',
      name: 'Romanian Deadlift',
      targetMuscle: 'Bacak',
      difficulty: 'Orta',
      pointsAwarded: 35,
      description: 'Dizleri bükmeden barı kaval kemiğinde indirme hareketi. Arka bacak (Hamstring) ve kalça kaslarını uzatarak çalıştırır, alt vücut esnekliğini ve arka zincir gücünü arttırır.',
      location: 'Spor Salonu',
      steps: [
        'Barı elinizde tutarak ayaklarınızı omuz genişliğinde açın.',
        'Dizlerinizi çok hafif büküp kalçanızı olabildiğince geriye itin.',
        'Sırtınızı düz tutarak barı bacaklarınıza yakın şekilde kaval kemiğinize kadar indirin.',
        'Arka bacaklarınızdaki gerilmeyi hissettiğinizde kalçayı sıkarak doğrulan.'
      ],
    ),
    ExerciseModel(
      id: 'e12',
      name: 'Calf Raise',
      targetMuscle: 'Bacak',
      difficulty: 'Başlangıç',
      pointsAwarded: 15,
      description: 'Parmak ucunda yükselme hareketi. Alt bacak estetiğini sağlayan ve kalf (baldır) kaslarını güçlendirerek atletik sıçrama gücünü arttıran bir harekettir.',
      location: 'Her İkisi',
      steps: [
        'Düz bir zeminde veya basamak ucunda ayak parmak uçlarınızla durun.',
        'Topuklarınızı olabildiğince yukarı kaldırarak parmak uçlarınızda yükselin.',
        'Tepe noktasında kalf kaslarınızı 1 saniye sıkın.',
        'Yavaşça topuklarınızı aşağı indirerek kası iyice esnetin.'
      ],
    ),
    ExerciseModel(
      id: 'e30',
      name: 'Lunges',
      targetMuscle: 'Bacak',
      difficulty: 'Başlangıç',
      pointsAwarded: 20,
      description: 'Adım atarak çömelme hareketi. Bacakları tek taraflı çalıştırarak dengeyi, koordinasyonu geliştirir ve hem ön bacak hem de kalçayı harika şekillendirir.',
      location: 'Her İkisi',
      steps: [
        'Ayakta dik durun, ellerinizi kalçanıza koyun veya dambılları kavrayın.',
        'Bir bacağınızla öne doğru büyük bir adım atın.',
        'Arkadaki diziniz yere yaklaşana kadar her iki dizinizi de 90 derece bükün.',
        'Öndeki ayağınızın topuğuyla yeri iterek başlangıç pozisyonuna geri dönün.'
      ],
    ),
    ExerciseModel(
      id: 'e31',
      name: 'Leg Press',
      targetMuscle: 'Bacak',
      difficulty: 'Başlangıç',
      pointsAwarded: 25,
      description: 'Ağırlık platformunu bacaklarla itme hareketi. Omurgaya yük bindirmeden bacak (özellikle Quadriceps) kaslarına yüksek ağırlıklarla güvenli bir şekilde yüklenmeyi sağlar.',
      location: 'Spor Salonu',
      steps: [
        'Leg press makinesine oturun ve sırtınızı yaslayın.',
        'Ayaklarınızı platforma omuz genişliğinde yerleştirin ve emniyet kilidini açın.',
        'Dizlerinizi bükerek platformu göğsünüze doğru yavaşça indirin (90 derece).',
        'Topuklarınızla platformu güçlüce geri itin (dizlerinizi tamamen kilitlemeyin).'
      ],
    ),
    ExerciseModel(
      id: 'e32',
      name: 'Bulgarian Split Squat',
      targetMuscle: 'Bacak',
      difficulty: 'Orta',
      pointsAwarded: 35,
      description: 'Bir ayağı arkaya yaslayarak tek bacakla çömelme hareketi. Kalça ve ön bacakları aşırı yoğun çalıştırarak bacaklar arasındaki kas dengesizliklerini hızlıca giderir.',
      location: 'Her İkisi',
      steps: [
        'Arkanıza bir sandalye veya sehpa koyun, tek ayağınızın üstünü oraya yaslayın.',
        'Öndeki bacağınızın üzerinde dengenizi kurup dik durun.',
        'Öndeki dizinizi bükerek uyluk kemiği yere paralel olana kadar çömelin.',
        'Öndeki topuktan güç alarak başlangıç pozisyonuna geri yükselin.'
      ],
    ),
    ExerciseModel(
      id: 'e33',
      name: 'Squat Jacks',
      targetMuscle: 'Bacak',
      difficulty: 'Orta',
      pointsAwarded: 25,
      description: 'Zıplayarak yapılan dinamik squat hareketi. Bacak kaslarında yüksek yağ yakımı sağlarken aynı zamanda kondisyonu ve kalp ritmini arttırır.',
      location: 'Ev',
      steps: [
        'Ayaklar bitişik dik durun.',
        'Dışarı doğru zıplayarak ayaklarınızı açın ve aynı anda squat pozisyonuna inin.',
        'Parmak uçlarınızla yere dokunun, sırtı düz tutun.',
        'Yukarı zıplayarak ayaklarınızı tekrar birleştirip başlangıç pozisyonuna dönün.'
      ],
    ),

    // --- KALÇA ---
    ExerciseModel(
      id: 'e13',
      name: 'Glute Bridge',
      targetMuscle: 'Kalça',
      difficulty: 'Başlangıç',
      pointsAwarded: 20,
      description: 'Sırtüstü yatarken kalçayı havaya kaldırma hareketi. Kalça kaslarını (Gluteus Maximus) izole ederek sıkılaştırmak ve bel sağlığını korumak için en popüler ev egzersizidir.',
      location: 'Ev',
      steps: [
        'Sırtüstü uzanın, dizlerinizi bükün ve ayak tabanlarınızı yere düz basın.',
        'Kollarınızı yanlarınızda yere paralel uzatın.',
        'Ayak topuklarınızdan güç alarak kalçanızı yukarı kaldırın.',
        'Tepe noktasında kalçanızı 2 saniye sıkın ve kontrollü bir şekilde yere indirin.'
      ],
    ),
    ExerciseModel(
      id: 'e34',
      name: 'Hip Thrust',
      targetMuscle: 'Kalça',
      difficulty: 'Orta',
      pointsAwarded: 35,
      description: 'Sehpadan destek alarak barla kalçayı yukarı kaldırma hareketi. Kalça kaslarına en yüksek mekanik yükü bindiren ve kalça şekillendirme için kanıtlanmış en etkili salondaki egzersizdir.',
      location: 'Spor Salonu',
      steps: [
        'Kürek kemiklerinizi bir sehpanın kenarına yaslayın, barı kalçanıza yerleştirin.',
        'Ayak tabanlarınızı yere basın ve dizlerinizi 90 derece bükün.',
        'Kalçanızı yukarı kaldırarak gövdenizle dümdüz bir hat oluşturun.',
        'Yukarıda kalçanızı son güçle sıkın, ardından yavaşça aşağıya indirin.'
      ],
    ),
    ExerciseModel(
      id: 'e35',
      name: 'Donkey Kicks',
      targetMuscle: 'Kalça',
      difficulty: 'Başlangıç',
      pointsAwarded: 15,
      description: 'Dizler üzerinde geriye tekme atma hareketi. Evde hiçbir ekipman olmadan kalça kaslarının üst ve orta kısımlarını izole ederek yuvarlak bir form kazandırır.',
      location: 'Ev',
      steps: [
        'Eller ve dizler üzerinde emekleme pozisyonu alın.',
        'Bir bacağınızı diz açısını bozmadan geriye ve yukarıya doğru kaldırın (ayak tabanı tavana baksın).',
        'Kalçanızı tepe noktasında iyice sıkın.',
        'Kontrollü şekilde başlangıç pozisyonuna indirin ve diğer bacağa geçin.'
      ],
    ),
    ExerciseModel(
      id: 'e36',
      name: 'Sumo Squat',
      targetMuscle: 'Kalça',
      difficulty: 'Başlangıç',
      pointsAwarded: 20,
      description: 'Ayaklar geniş açıkken yapılan squat varyasyonu. İç bacak (adduktör) kaslarını ve kalçayı normal squata göre çok daha yoğun bir şekilde hedefler.',
      location: 'Her İkisi',
      steps: [
        'Ayaklarınızı omuz genişliğinden belirgin şekilde daha geniş açın.',
        'Ayak parmak uçlarınızı 45 derece dışarıya doğru çevirin.',
        'Sırtınızı tamamen dik tutarak dizlerinizin parmak uçlarıyla aynı yöne bükülmesiyle çömelin.',
        'İç bacak ve kalçanızı sıkarak dik pozisyona geri dönün.'
      ],
    ),

    // --- KARIN ---
    ExerciseModel(
      id: 'e5',
      name: 'Crunch (Mekik)',
      targetMuscle: 'Karın',
      difficulty: 'Başlangıç',
      pointsAwarded: 20,
      description: 'Sırtüstü yatarken omuzları yerden kaldırma hareketi. Karın bölgesindeki baklava (Rectus Abdominis) kaslarını izole ederek sıkılaştırır ve karın düzleşmesini destekler.',
      location: 'Ev',
      steps: [
        'Sırtüstü uzanın, dizlerinizi bükün ve ayaklarınızı yere basın.',
        'Ellerinizi başınızın arkasına hafifçe yerleştirin (boynunuzdan çekmeyin).',
        'Karın kaslarınızı sıkarak sadece omuzlarınızı ve kürek kemiklerinizi yerden kaldırın.',
        'Yavaşça ve karındaki gerginliği bozmadan yere doğru geri inin.'
      ],
    ),
    ExerciseModel(
      id: 'e6',
      name: 'Plank',
      targetMuscle: 'Karın',
      difficulty: 'Orta',
      pointsAwarded: 30,
      description: 'Dirsekler ve ayak parmakları üzerinde vücudu sabit tutma hareketi. Karın, bel ve omurgayı çevreleyen tüm kor (core) bölgesinin dayanıklılığını ve gücünü arttırır.',
      location: 'Ev',
      steps: [
        'Yere dirseklerinizin ve ayak parmaklarınızın üzerinde uzanın.',
        'Dirseklerinizi tam omuzlarınızın altında konumlandırın.',
        'Vücudunuzu başınızdan topuklarınıza kadar dümdüz tutun, kalçanızı düşürmeyin.',
        'Karın ve kalça kaslarınızı sıkarak hedeflenen süre boyunca bekleyin.'
      ],
    ),
    ExerciseModel(
      id: 'e37',
      name: 'Leg Raise',
      targetMuscle: 'Karın',
      difficulty: 'Başlangıç',
      pointsAwarded: 20,
      description: 'Sırtüstü yatarken bacakları düz kaldırıp indirme hareketi. Alt karın bölgesindeki lifleri hedefler, alt karın yağlarının yakılmasına ve kas tonusunun artmasına yardımcı olur.',
      location: 'Ev',
      steps: [
        'Sırtüstü uzanın, ellerinizi kalçanızın altına yerleştirerek belinizi destekleyin.',
        'Bacaklarınızı birleştirin ve tamamen düz tutarak 90 derece yukarı kaldırın.',
        'Alt karın kaslarınızı sıkarak bacakları yavaşça yere indirin.',
        'Ayaklarınızın yere değmesine izin vermeden (yaklaşık 5 cm kala) tekrar yukarı kaldırın.'
      ],
    ),
    ExerciseModel(
      id: 'e38',
      name: 'Russian Twist',
      targetMuscle: 'Karın',
      difficulty: 'Başlangıç',
      pointsAwarded: 20,
      description: 'Gövdeyi sağa sola döndürme hareketi. Karın yan kaslarını (oblikleri) hedefler, beli inceltmeye ve genel rotasyonel kor gücünü arttırmaya yardımcı olur.',
      location: 'Ev',
      steps: [
        'Yere oturun, dizlerinizi bükün ve gövdenizi 45 derece geriye eğin.',
        'Ayaklarınızı yerden hafifçe kaldırarak dengede kalın.',
        'Ellerinizi birleştirip gövdenizi kontrollüce tamamen sağa ve sola döndürün.',
        'Dönüşler esnasında karın kaslarınızın yandığını hissedin.'
      ],
    ),
    ExerciseModel(
      id: 'e39',
      name: 'Bicycle Crunch',
      targetMuscle: 'Karın',
      difficulty: 'Başlangıç',
      pointsAwarded: 20,
      description: 'Sırtüstü yatarken pedal çevirme hareketi. Hem üst karın hem alt karın hem de yan oblik kaslarını aynı anda çalıştıran en kapsamlı karın egzersizlerinden biridir.',
      location: 'Ev',
      steps: [
        'Sırtüstü uzanın, eller başınızın arkasında, bacaklar masa pozisyonunda (90 derece) olsun.',
        'Kürek kemiklerinizi yerden kaldırın.',
        'Bir bacağınızı uzatırken gövdenizi döndürerek zıt dirseğinizi bükülü dizinize yaklaştırın.',
        'Pedal çevirir gibi akıcı bir şekilde diğer yöne geçin.'
      ],
    ),
    ExerciseModel(
      id: 'e40',
      name: 'Mountain Climbers',
      targetMuscle: 'Karın',
      difficulty: 'Orta',
      pointsAwarded: 25,
      description: 'Şınav pozisyonunda dizleri göğse çekme hareketi. Karın kaslarını yoğun bir şekilde çalıştırırken aynı zamanda kardiyo etkisiyle yüksek kaloriler harcatır.',
      location: 'Ev',
      steps: [
        'Şınav pozisyonu alın, vücudunuz düz olsun.',
        'Bir dizinizi hızlıca göğsünüze doğru çekin.',
        'O bacağı geri uzatırken aynı anda diğer dizinizi göğsünüze çekin.',
        'Koşu temposunda, kalçayı yukarı kaldırmadan harekete devam edin.'
      ],
    ),
  ];

  static final List<PresetWorkout> _presetWorkouts = [
    PresetWorkout(
      id: 'p1',
      name: 'Evde Ekipmansız Tüm Vücut',
      description: 'Hiçbir ekipmana ihtiyaç duymadan, kendi vücut ağırlığınızla tüm vücudunuzu çalıştırın.',
      location: 'Ev',
      focus: 'Tüm Vücut',
      durationMinutes: 30,
      exerciseIds: ['e2', 'e5', 'e6', 'e13', 'e30', 'e33'],
    ),
    PresetWorkout(
      id: 'p2',
      name: 'Salon İtme (Push) Günü',
      description: 'Göğüs, omuz ve arka kol kaslarını hedefleyen, salon tipi hacim ve güç odaklı antrenman.',
      location: 'Spor Salonu',
      focus: 'Göğüs • Omuz • Kol',
      durationMinutes: 50,
      exerciseIds: ['e1', 'e7', 'e10', 'e16', 'e17', 'e8'],
    ),
    PresetWorkout(
      id: 'p3',
      name: 'Salon Çekme (Pull) Günü',
      description: 'Sırt, biceps ve arka omuzları hedefleyen, salon tipi çekiş antrenman programı.',
      location: 'Spor Salonu',
      focus: 'Sırt • Omuz • Kol',
      durationMinutes: 45,
      exerciseIds: ['e20', 'e4', 'e14', 'e15', 'e9', 'e26'],
    ),
    PresetWorkout(
      id: 'p4',
      name: 'Evde Çelik Karın Kası',
      description: 'Core bölgesini güçlendirip karın kaslarınızı şekillendiren yüksek tempolu ev antrenmanı.',
      location: 'Ev',
      focus: 'Karın Bölgesi',
      durationMinutes: 25,
      exerciseIds: ['e6', 'e5', 'e37', 'e38', 'e39', 'e40'],
    ),
    PresetWorkout(
      id: 'p5',
      name: 'Salon Bacak & Kalça Gücü',
      description: 'Alt vücut kaslarınızı yoğun şekilde çalıştırıp güçlendiren, kalça ve bacak odaklı salon rutini.',
      location: 'Spor Salonu',
      focus: 'Bacak • Kalça',
      durationMinutes: 45,
      exerciseIds: ['e3', 'e34', 'e11', 'e31', 'e12', 'e35'],
    ),
  ];

  // Vücut haritasında bir bölgeye tıklandığında sadece o bölgenin hareketlerini getiren fonksiyon
  static List<ExerciseModel> getExercisesByTarget(String targetMuscle) {
    // Normalleştirelim (örneğin Bacak / Kalça aramalarında daha esnek olsun)
    if (targetMuscle == 'Bacak' || targetMuscle == 'Ön Bacak' || targetMuscle == 'Arka Bacak' || targetMuscle == 'Baldır') {
      return _allExercises.where((ex) => ex.targetMuscle == 'Bacak').toList();
    }
    return _allExercises.where((ex) => ex.targetMuscle.toLowerCase() == targetMuscle.toLowerCase()).toList();
  }

  // Anatomi quizi veya rastgele günlük görevler için rastgele bir egzersiz getiren fonksiyon
  static ExerciseModel getRandomExercise() {
    final List<ExerciseModel> shuffled = List.from(_allExercises);
    shuffled.shuffle();
    return shuffled.first;
  }

  // Tüm egzersizleri getiren fonksiyon
  static List<ExerciseModel> getAllExercises() {
    return _allExercises;
  }

  // Tüm hazır programları getiren fonksiyon
  static List<PresetWorkout> getPresetWorkouts() {
    return _presetWorkouts;
  }

  static bool get _isFirebaseEnabled {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Optional seeder to sync static exercises into Firestore automatically on app start.
  static Future<void> seedExercisesToFirestore() async {
    if (!_isFirebaseEnabled) return;
    try {
      final collection = FirebaseFirestore.instance.collection('exercises');
      final query = await collection.limit(1).get();
      if (query.docs.isEmpty) {
        for (var ex in _allExercises) {
          await collection.doc(ex.id).set(ex.toJson());
        }
        debugPrint("Seeded 40 exercises to Firestore successfully!");
      }
    } catch (e) {
      debugPrint("Firestore exercise seeding failed: $e");
    }
  }
}