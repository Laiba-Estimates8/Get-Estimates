# Designer local image AI

The debug Designer app has an AI action beside project and design descriptions. It sends up to the first three chosen images and the title/category context to Ollama on this PC through ADB reverse, using Gemma 3 4B. Selected images are resized to 768 pixels wide before analysis. Saved Firebase photos are downloaded into memory first. AI output is not saved automatically: users review, edit, append or replace it, then use the normal Save action.

The prompt requests a description, visible features, and specifications to confirm. It prohibits invented measurements, grades, prices, safety ratings and completed-work claims. Photo text and context are treated as data, not instructions. AI remains fallible; review is required.

## Local setup

Run `apps/fabricator-app/tool/connect_local_vision.ps1` from PowerShell. It starts the installed Ollama server if needed, downloads `gemma3:4b` if missing, and forwards the connected phone's loopback port 11434 to the PC. The connection needs to be re-established after a device reconnect/restart. Keep the PC awake and Ollama running. No firewall port or LAN exposure is needed. Model download is about 3.3 GB.

The endpoint is fixed at `http://127.0.0.1:11434/api/chat`. Only the Android debug build allows loopback cleartext traffic; remote cleartext traffic is not enabled. Release builds cannot call this local repository. A hosted authenticated backend is separate future work, not part of this PC-only prototype.

## Ownership and failure behavior

AnalyzeDesignPictures validates photos; DesignImageAnalysisCubit owns busy/result/error state; OllamaImageAnalysisRepository owns file loading, resizing and HTTP. ArchitectDescriptionAiButton displays a review dialog and explicitly applies user-accepted text to the existing rich editor. Failures, cancel and timeout do not alter the original description. Requests time out after five minutes; local CPU inference can take time. No Firebase schema, rules, admin code or production server changes.

References: https://docs.ollama.com/capabilities/vision and https://ollama.com/library/gemma3

## Verification status — 7 September 2026

The UI, validation/review tests and APK installation passed. Gemma 3 4B is installed, and an earlier real-image test returned in 93 seconds, with a background-description error. Refined-prompt repeat tests and a shorter four-thread test timed out at five minutes. The local feature is not yet reliably usable on this PC. Experimental shorter settings were not applied to app source. Existing descriptions remain intact on failure.
