// Expo's native winter runtime patches web-compatible globals during module
// initialization. Initialize React Native's globals first in the release bundle.
require('react-native/Libraries/Core/InitializeCore');

const { registerRootComponent } = require('expo');
const App = require('./App').default;

registerRootComponent(App);
