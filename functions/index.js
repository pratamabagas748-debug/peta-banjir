const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { initializeApp } = require('firebase-admin/app');
const { getMessaging } = require('firebase-admin/messaging');

initializeApp();

/**
 * Mengirim notifikasi push FCM ke topic area (`flood_alerts_<geohash4>`)
 * setiap kali ada laporan banjir baru dengan tingkat keparahan `heavy` (> 70 cm).
 */
exports.notifyHeavyFloodReport = onDocumentCreated(
  'flood_reports/{reportId}',
  async (event) => {
    const data = event.data?.data();
    if (!data) return;
    if (data.severity !== 'heavy') return;

    const geohash = String(data.geohash || '');
    if (geohash.length < 4) return;

    const topic = `flood_alerts_${geohash.substring(0, 4)}`;
    const waterLevel = data.waterLevelCm ?? 0;
    const description = String(data.description || 'Segera hindari area ini.');

    await getMessaging().send({
      topic,
      notification: {
        title: `Peringatan Banjir Berat (${waterLevel} cm)`,
        body: description.slice(0, 120),
      },
      data: {
        reportId: event.params.reportId,
        severity: 'heavy',
      },
    });
  },
);
