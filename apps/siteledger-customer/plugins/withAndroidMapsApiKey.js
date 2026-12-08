const { withAndroidManifest } = require('@expo/config-plugins');

module.exports = function withAndroidMapsApiKey(config, { apiKey }) {
  return withAndroidManifest(config, (modConfig) => {
    const application = modConfig.modResults.manifest.application?.[0];
    if (!application) throw new Error('Android manifest has no application element');

    const metadata = application['meta-data'] ?? (application['meta-data'] = []);
    const keyName = 'com.google.android.geo.API_KEY';
    const existing = metadata.find((entry) => entry.$?.['android:name'] === keyName);

    if (existing) {
      existing.$['android:value'] = apiKey;
    } else {
      metadata.push({ $: { 'android:name': keyName, 'android:value': apiKey } });
    }

    return modConfig;
  });
};
