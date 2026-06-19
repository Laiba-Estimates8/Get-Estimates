"""
Facebook & Instagram QR Counter
--------------------------------
A simplified PyQt5 app: it watches your webcam for QR codes, and only
counts/stores scans of getestimates.pk's own Facebook or Instagram page:
    - https://www.facebook.com/getestimates.pk/
    - https://www.instagram.com/getestimates.pk/
Any other QR code (or barcode) is ignored.

The count and scan history are saved to "fb_ig_scan_data.json" (next to
this script), so they survive closing and reopening the app.

Requirements:
    pip install PyQt5 opencv-python pyzbar firebase-admin

On Linux you may also need the zbar shared library:
    sudo apt-get install libzbar0

Firebase integration (optional):
    - Set BARCODE_FIREBASE_SYNC=on to force sync.
    - Set BARCODE_FIREBASE_PROJECT_ID and BARCODE_FIREBASE_COLLECTION if needed
      (defaults: get-estimates-pk / social_media_tracking).
    - Set BARCODE_FIREBASE_CREDENTIALS_PATH to the service account JSON file path.

Run:
    python fb_instagram_qr_counter.py
"""

import sys
import os
import json
import threading
from datetime import datetime

import cv2
from pyzbar import pyzbar
from PyQt5.QtCore import Qt, QTimer, pyqtSignal
from PyQt5.QtGui import QImage, QPixmap
from PyQt5.QtWidgets import (
    QApplication, QMainWindow, QWidget, QLabel, QPushButton,
    QVBoxLayout, QHBoxLayout, QListWidget, QMessageBox
)

try:
    from firebase_admin import credentials, firestore
    import firebase_admin
except ImportError:
    firebase_admin = None
    credentials = None
    firestore = None

DATA_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fb_ig_scan_data.json")
SYNC_DATA_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fb_ig_scan_sync_state.json")

FIREBASE_PROJECT_ID = os.getenv("BARCODE_FIREBASE_PROJECT_ID", "get-estimates-pk")
FIREBASE_COLLECTION = os.getenv("BARCODE_FIREBASE_COLLECTION", "social_media_tracking")
FIREBASE_CREDENTIALS_PATH = os.getenv(
    "BARCODE_FIREBASE_CREDENTIALS_PATH",
    os.getenv("GOOGLE_APPLICATION_CREDENTIALS", ""),
).strip()
SYNC_SETTING = os.getenv("BARCODE_FIREBASE_SYNC", "auto").strip().lower()
SYNC_ENABLED = SYNC_SETTING in {"1", "true", "yes", "on", "auto"}

# Only QR codes whose link contains one of these path fragments will be
# counted. Matching is case-insensitive and ignores http/https and trailing
# slashes, so small variations in how the link is encoded still match.
TARGET_PAGES = {
    "facebook.com/getestimates.pk": "Facebook",
    "instagram.com/getestimates.pk": "Instagram",
}


def detect_platform(url: str):
    """Return 'Facebook', 'Instagram', or None if the link isn't one of our pages."""
    low = url.lower().rstrip("/")
    for fragment, name in TARGET_PAGES.items():
        if fragment in low:
            return name
    return None


class SocialScanSync:
    def __init__(self):
        self.enabled = bool(SYNC_ENABLED)
        self._db = None
        self._collection = None
        self.status_message = "Firebase sync ready."
        self.synced_scan_keys = set()
        self._load_sync_state()
        if self.enabled:
            self._initialize_firestore()
        else:
            self.status_message = "Firebase sync disabled by BARCODE_FIREBASE_SYNC."

    def _load_sync_state(self):
        if not os.path.exists(SYNC_DATA_FILE):
            return
        try:
            with open(SYNC_DATA_FILE, "r", encoding="utf-8") as f:
                payload = json.load(f)
        except (OSError, json.JSONDecodeError):
            return

        keys = payload.get("syncedScanKeys", [])
        if isinstance(keys, list):
            self.synced_scan_keys = {str(item) for item in keys if str(item).strip()}

    def _set_status(self, message):
        self.status_message = str(message).strip()

    def _initialize_firestore(self):
        if firebase_admin is None or credentials is None or firestore is None:
            self._set_status("Firebase sync unavailable: install firebase-admin with 'py -m pip install firebase-admin'.")
            print("Warning: firebase-admin is not installed. Install with: py -m pip install firebase-admin")
            self.enabled = False
            return

        try:
            if not firebase_admin._apps:
                options = {"projectId": FIREBASE_PROJECT_ID} if FIREBASE_PROJECT_ID else None
                if FIREBASE_CREDENTIALS_PATH:
                    resolved_path = os.path.expandvars(os.path.expanduser(FIREBASE_CREDENTIALS_PATH))
                    cred = credentials.Certificate(resolved_path)
                    if options:
                        firebase_admin.initialize_app(cred, options)
                    else:
                        firebase_admin.initialize_app(cred)
                else:
                    if options:
                        firebase_admin.initialize_app(options=options)
                    else:
                        firebase_admin.initialize_app()
            self._db = firestore.client()
            self._collection = self._db.collection(FIREBASE_COLLECTION)
            self.enabled = True
            self._set_status(f"Firebase sync ready: {FIREBASE_PROJECT_ID}/{FIREBASE_COLLECTION}")
        except Exception as e:  # pragma: no cover - startup dependency/network failure
            print(f"Warning: could not initialize Firebase sync ({e})")
            self._set_status(f"Firebase sync failed: {e}")
            self.enabled = False

    def queue_scan(self, platform, link, scanned_at):
        if not self.enabled:
            return False
        if not self._collection:
            return False

        scan_key = self._make_scan_key(platform, link, scanned_at)
        if scan_key in self.synced_scan_keys:
            return True

        payload = {
            "platform": platform.lower(),
            "label": f"{platform} QR Scan",
            "profileUrl": link,
            "campaignUrl": link,
            "utmSource": "qr_counter",
            "utmMedium": "desktop_scanner",
            "utmCampaign": "",
            "notes": "Auto logged from barcode_scan_counter desktop scanner.",
            "source": "barcode_scan_counter",
            "scanTarget": link,
            "scanSource": "desktop_pos",
            "scanTime": scanned_at.strftime("%Y-%m-%d %H:%M:%S"),
            "createdAt": firestore.SERVER_TIMESTAMP if firestore is not None else None,
            "updatedAt": firestore.SERVER_TIMESTAMP if firestore is not None else None,
        }

        try:
            self._collection.add(payload)
            self._persist_sync_marker(scanned_at, platform, link, scan_key)
            self._set_status(f"Last synced: {platform} at {scanned_at.strftime('%Y-%m-%d %H:%M:%S')}")
            return True
        except Exception as e:
            print(f"Warning: could not sync scan to Firebase ({e})")
            self._set_status(f"Firebase sync failed: {e}")
            return False

    def _make_scan_key(self, platform, link, scanned_at):
        return f"{platform}|{link}|{scanned_at.strftime('%Y-%m-%d %H:%M:%S')}"

    def sync_history(self, history_rows):
        if not self.enabled or not self._collection:
            return 0

        synced_count = 0
        for entry in history_rows:
            platform = str(entry.get("platform", "")).strip()
            link = str(entry.get("link", "")).strip()
            time_str = str(entry.get("time", "")).strip()
            if not platform or not link or not time_str:
                continue
            try:
                scanned_at = datetime.strptime(time_str, "%Y-%m-%d %H:%M:%S")
            except ValueError:
                continue
            if self.queue_scan(platform, link, scanned_at):
                synced_count += 1

        if synced_count:
            self._set_status(f"Backfilled {synced_count} scan(s) to Firebase.")
        return synced_count

    def _persist_sync_marker(self, scanned_at, platform, link, scan_key):
        self.synced_scan_keys.add(scan_key)
        try:
            with open(SYNC_DATA_FILE, "w", encoding="utf-8") as f:
                json.dump(
                    {
                        "lastSyncedAt": scanned_at.strftime("%Y-%m-%d %H:%M:%S"),
                        "platform": platform,
                        "link": link,
                        "syncedScanKeys": sorted(self.synced_scan_keys),
                    },
                    f,
                    indent=2,
                )
        except OSError:
            pass


class SocialQRCounter(QMainWindow):
    sync_status_changed = pyqtSignal(str)

    def __init__(self):
        super().__init__()
        self.setWindowTitle("Facebook & Instagram QR Counter")
        self.resize(520, 700)

        self.capture = None
        self.timer = QTimer()
        self.timer.timeout.connect(self.update_frame)
        self.scanner_sync = SocialScanSync()
        self.sync_status_changed.connect(self._update_sync_status_label)

        self.scan_count = 0
        self.last_code = None  # last MATCHED link seen, to avoid re-counting while held

        self._build_ui()
        self.load_data()

    # ---------------------------------------------------------- UI setup
    def _build_ui(self):
        central = QWidget()
        self.setCentralWidget(central)
        layout = QVBoxLayout(central)

        self.video_label = QLabel("Camera feed will appear here")
        self.video_label.setAlignment(Qt.AlignCenter)
        self.video_label.setMinimumSize(480, 360)
        self.video_label.setStyleSheet("background-color: #222; color: white;")
        layout.addWidget(self.video_label)

        self.count_label = QLabel("Scans: 0")
        self.count_label.setAlignment(Qt.AlignCenter)
        self.count_label.setStyleSheet("font-size: 26px; font-weight: bold; padding: 10px;")
        layout.addWidget(self.count_label)

        self.sync_status_label = QLabel(self.scanner_sync.status_message)
        self.sync_status_label.setAlignment(Qt.AlignCenter)
        self.sync_status_label.setWordWrap(True)
        self.sync_status_label.setStyleSheet("font-size: 12px; color: #555; padding: 0 12px 8px 12px;")
        layout.addWidget(self.sync_status_label)

        btn_row = QHBoxLayout()
        self.start_btn = QPushButton("Start Scanning")
        self.start_btn.clicked.connect(self.toggle_scanning)
        btn_row.addWidget(self.start_btn)

        self.reset_btn = QPushButton("Reset")
        self.reset_btn.clicked.connect(self.reset_count)
        btn_row.addWidget(self.reset_btn)
        layout.addLayout(btn_row)

        layout.addWidget(QLabel("Recent Scans"))
        self.history_list = QListWidget()
        self.history_list.setMaximumHeight(180)
        layout.addWidget(self.history_list)

    def _update_sync_status_label(self, message):
        self.sync_status_label.setText(str(message))

    # ------------------------------------------------------- camera logic
    def toggle_scanning(self):
        if self.timer.isActive():
            self.stop_scanning()
        else:
            self.start_scanning()

    def start_scanning(self):
        self.capture = cv2.VideoCapture(0)
        if not self.capture.isOpened():
            QMessageBox.warning(self, "Camera Error", "Could not open the webcam.")
            self.capture = None
            return
        self.timer.start(30)  # ~33 fps
        self.start_btn.setText("Stop Scanning")

    def stop_scanning(self):
        self.timer.stop()
        if self.capture is not None:
            self.capture.release()
            self.capture = None
        self.start_btn.setText("Start Scanning")
        self.video_label.setText("Camera stopped")

    def update_frame(self):
        if self.capture is None:
            return
        ok, frame = self.capture.read()
        if not ok:
            return

        codes = pyzbar.decode(frame)
        matched_data = None

        for code in codes:
            if code.type != "QRCODE":
                continue  # ignore regular barcodes — only QR codes count here

            data = code.data.decode("utf-8", errors="replace")
            platform = detect_platform(data)
            x, y, w, h = code.rect

            if platform:
                color = (0, 255, 0)       # green = match
                label = platform
                matched_data = data
            else:
                color = (0, 0, 255)       # red = ignored, not FB/IG
                label = "Not FB/IG"

            cv2.rectangle(frame, (x, y), (x + w, y + h), color, 2)
            cv2.putText(frame, label, (x, y - 10),
                        cv2.FONT_HERSHEY_SIMPLEX, 0.6, color, 2)

            if platform and data != self.last_code:
                self.register_scan(platform, data)

        # Reset once nothing matched is in frame, so the same link can be
        # counted again the next time it's shown.
        self.last_code = matched_data

        self.display_frame(frame)

    def register_scan(self, platform, link):
        self.scan_count += 1
        self.count_label.setText(f"Scans: {self.scan_count}")

        timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        scanned_at = datetime.strptime(timestamp, "%Y-%m-%d %H:%M:%S")
        self.history_list.addItem(f"[{platform}]  {link}   —   {timestamp}")
        self.history_list.scrollToBottom()
        self.save_data()
        if self.scanner_sync.enabled:
            threading.Thread(
                target=self._sync_scan_in_background,
                args=(platform, link, scanned_at),
                daemon=True,
            ).start()

    def _sync_scan_in_background(self, platform, link, scanned_at):
        self.scanner_sync.queue_scan(platform, link, scanned_at)
        self.sync_status_changed.emit(self.scanner_sync.status_message)

    def display_frame(self, frame):
        rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
        h, w, ch = rgb.shape
        qimg = QImage(rgb.data, w, h, ch * w, QImage.Format_RGB888)
        pixmap = QPixmap.fromImage(qimg).scaled(
            self.video_label.width(), self.video_label.height(), Qt.KeepAspectRatio
        )
        self.video_label.setPixmap(pixmap)

    # -------------------------------------------------------------- misc
    def load_data(self):
        if not os.path.exists(DATA_FILE):
            return
        try:
            with open(DATA_FILE, "r", encoding="utf-8") as f:
                payload = json.load(f)
        except (OSError, json.JSONDecodeError):
            return

        self.scan_count = payload.get("count", 0)
        self.count_label.setText(f"Scans: {self.scan_count}")

        for entry in payload.get("history", []):
            platform = entry.get("platform", "")
            link = entry.get("link", "")
            time_str = entry.get("time", "")
            self.history_list.addItem(f"[{platform}]  {link}   —   {time_str}")
        self.history_list.scrollToBottom()
        synced_count = self.scanner_sync.sync_history(payload.get("history", []))
        if synced_count or not self.scanner_sync.enabled:
            self._update_sync_status_label(self.scanner_sync.status_message)

    def save_data(self):
        history = []
        for i in range(self.history_list.count()):
            text = self.history_list.item(i).text()
            # text format: "[Platform]  link   —   time"
            try:
                platform = text.split("]", 1)[0].lstrip("[")
                rest = text.split("]", 1)[1].strip()
                link, time_str = rest.rsplit("—", 1)
                history.append({
                    "platform": platform.strip(),
                    "link": link.strip(),
                    "time": time_str.strip(),
                })
            except (IndexError, ValueError):
                continue

        payload = {"count": self.scan_count, "history": history}
        try:
            with open(DATA_FILE, "w", encoding="utf-8") as f:
                json.dump(payload, f, indent=2)
        except OSError as e:
            print(f"Warning: could not save scan data ({e})")

    def reset_count(self):
        reply = QMessageBox.question(
            self, "Reset",
            "This will permanently clear the saved scan count and history. Continue?",
            QMessageBox.Yes | QMessageBox.No, QMessageBox.No
        )
        if reply != QMessageBox.Yes:
            return

        self.scan_count = 0
        self.last_code = None
        self.count_label.setText("Scans: 0")
        self.history_list.clear()
        self.save_data()

    def closeEvent(self, event):
        self.stop_scanning()
        event.accept()


def main():
    app = QApplication(sys.argv)
    window = SocialQRCounter()
    window.show()
    sys.exit(app.exec_())


if __name__ == "__main__":
    main()
