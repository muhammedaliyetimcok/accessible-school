String buildFacePersonStatus({
  required int faceCount,
  required bool personDetected,
}) {
  if (faceCount == 0 && !personDetected) {
    return "Yuz veya kisi algilanamadi. Kamerayi daha yakin tutun.";
  }
  if (faceCount > 0 && personDetected) {
    return "$faceCount yuz algilandi. Ayrica kisi varligi dogrulandi.";
  }
  if (faceCount > 0) {
    return "$faceCount yuz algilandi.";
  }
  return "Kisi algilandi.";
}
