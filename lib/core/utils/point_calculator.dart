class PointCalculator {
  // Senin tasarladığın rütbe (lig) sınırları
  static const int ironThreshold = 351;
  static const int bronzeThreshold = 702;
  static const int silverThreshold = 1170;
  static const int goldThreshold = 1755;
  static const int vipThreshold = 2340;

  // 1. Puana göre mevcut rütbeyi hesaplayan fonksiyon
  static String calculateRank(int points) {
    if (points >= vipThreshold) return 'VIP';
    if (points >= goldThreshold) return 'Altın';
    if (points >= silverThreshold) return 'Gümüş';
    if (points >= bronzeThreshold) return 'Bronz';
    if (points >= ironThreshold) return 'Demir';
    return 'Başlangıç';
  }

  // 2. VIP olup olmadığını kontrol eden fonksiyon
  static bool checkVipStatus(int points) {
    return points >= vipThreshold;
  }

  // 3. Bir sonraki rütbeye ne kadar puan kaldığını hesaplayan fonksiyon (Arayüzdeki Progress Bar için)
  static int pointsToNextRank(int points) {
    if (points >= vipThreshold) return 0; // Maksimum seviye
    if (points >= goldThreshold) return vipThreshold - points;
    if (points >= silverThreshold) return goldThreshold - points;
    if (points >= bronzeThreshold) return silverThreshold - points;
    if (points >= ironThreshold) return bronzeThreshold - points;
    return ironThreshold - points;
  }
}