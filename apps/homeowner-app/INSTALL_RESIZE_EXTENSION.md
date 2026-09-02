Steps to install Firebase Storage Resize Images extension using the params file

1) Edit the params file and replace <PROJECT_BUCKET> and <PROJECT_ID>:

- resize-ext-params.json (exact copy you provided)
- resize-ext-params-sanitized.json (validator-friendly version)

2) From your project root run (choose one params file):

# interactive install (recommended)
firebase ext:install storage-resize-images --project=<PROJECT_ID>

# non-interactive using params file (replace filename and project id):
firebase ext:install storage-resize-images --project=<PROJECT_ID> --params=resize-ext-params-sanitized.json

3) After install: open Firebase Console → Extensions → Storage Resize Images and confirm configuration.

Notes
- If the installer rejects the `FAILED_OUTPUT_PATH` value (no slashes allowed), use the sanitized file which uses `thumbnails_failed_{filename}`.
- If the installer UI asks for Output options JSON, use the `OUTPUT_OPTIONS` JSON object already present in the sanitized file: { "jpg": { "width":400, "height":400 } }.
- I cannot run these commands from here because they require your Firebase credentials. I created the params files above so you can run the install locally.

If you want, paste any installer error text and I'll update the params file accordingly.
