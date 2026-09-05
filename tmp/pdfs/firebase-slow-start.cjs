const path = require('node:path');
const portUtils = require(path.resolve(__dirname, '../../backend/firebase/rules-tests/node_modules/firebase-tools/lib/emulator/portUtils.js'));
const wait = portUtils.waitForPortUsed;
portUtils.waitForPortUsed = (port, host, timeout) => wait(port, host, Math.max(timeout || 0, 240000));
