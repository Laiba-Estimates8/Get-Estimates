import imageCompression from "browser-image-compression";

/** Matches admin requirement: small payload, sharp enough for window frames. */
export const CATEGORY_IMAGE_COMPRESSION_OPTIONS = {
  maxSizeMB: 0.2,
  maxWidthOrHeight: 1200,
  initialQuality: 0.8,
  useWebWorker: true,
};

export async function compressCategoryImageFile(file) {
  if (!(file instanceof File)) {
    throw new TypeError("Expected a File.");
  }
  if (!file.type.startsWith("image/")) {
    throw new Error("Please choose an image file.");
  }
  return imageCompression(file, CATEGORY_IMAGE_COMPRESSION_OPTIONS);
}

/**
 * Gentler compression targets for product photos uploaded to Firebase Storage
 * (Firestore stores only the download URL, not base64).
 */
export const PRODUCT_IMAGE_STORAGE_COMPRESSION_OPTIONS = {
  maxSizeMB: 2,
  maxWidthOrHeight: 2200,
  initialQuality: 0.9,
  useWebWorker: true,
};

/**
 * Validate image file for Firebase Storage uploads without resizing/compression (faster, avoids timeouts on slow CPUs).
 *
 * @param {File} file
 * @returns {File}
 */
export function prepareProductImageFileForUpload(file) {
  if (!(file instanceof File)) {
    throw new TypeError("Expected a File.");
  }
  if (!file.type.startsWith("image/")) {
    throw new Error("Please choose an image file.");
  }
  if (!(file.size > 0)) {
    throw new Error("Please choose a non-empty image file.");
  }
  return file;
}

/**
 * Resize/compress for Storage (legacy slower path). Prefer {@link prepareProductImageFileForUpload} for homeowner product uploads.
 * @param {File} file
 * @returns {Promise<Blob|File>}
 */
export async function compressProductImageForStorage(file) {
  if (!(file instanceof File)) {
    throw new TypeError("Expected a File.");
  }
  if (!file.type.startsWith("image/")) {
    throw new Error("Please choose an image file.");
  }
  return imageCompression(file, PRODUCT_IMAGE_STORAGE_COMPRESSION_OPTIONS);
}

/**
 * Returns a full data URL (`data:image/jpeg;base64,...`) for Firestore `imageCode` or `<img src>`.
 * The payload after `base64,` is the raw Base64 string.
 */
/** Stricter targets for one-time Storage → Firestore migration (large legacy PNGs). */
export const MIGRATION_IMAGE_COMPRESSION_OPTIONS = {
  maxSizeMB: 0.18,
  maxWidthOrHeight: 1600,
  initialQuality: 0.72,
  useWebWorker: true,
};

/**
 * Like {@link fileToBase64DataUrl} but tuned for migrating multi‑MB Storage files under Firestore’s 1 MiB doc cap.
 */
export async function fileToBase64DataUrlForMigration(file) {
  if (!(file instanceof File)) {
    throw new TypeError("Expected a File.");
  }
  if (!file.type.startsWith("image/")) {
    throw new Error("Not an image file.");
  }
  const compressed = await imageCompression(file, MIGRATION_IMAGE_COMPRESSION_OPTIONS);
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onloadend = () => {
      const result = reader.result;
      if (typeof result !== "string") {
        reject(new Error("Could not read image."));
        return;
      }
      resolve(result);
    };
    reader.onerror = () => reject(reader.error ?? new Error("Read failed."));
    reader.readAsDataURL(compressed);
  });
}

export async function fileToBase64DataUrl(file) {
  const compressed = await compressCategoryImageFile(file);
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onloadend = () => {
      const result = reader.result;
      if (typeof result !== "string") {
        reject(new Error("Could not read image."));
        return;
      }
      resolve(result);
    };
    reader.onerror = () => reject(reader.error ?? new Error("Read failed."));
    reader.readAsDataURL(compressed);
  });
}

/** Strips the `data:*;base64,` prefix when you need only the raw Base64 characters. */
export function dataUrlToRawBase64(dataUrl) {
  const s = String(dataUrl);
  const idx = s.indexOf("base64,");
  if (idx === -1) return s;
  return s.slice(idx + 7);
}
