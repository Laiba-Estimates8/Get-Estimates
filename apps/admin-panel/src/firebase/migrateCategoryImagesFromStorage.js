import {
  collection,
  deleteField,
  doc,
  getDocs,
  serverTimestamp,
  updateDoc,
} from "firebase/firestore";
import { deleteObject, getBlob, ref } from "firebase/storage";
import { db, storage } from "./config";
import { fileToBase64DataUrl } from "../utils/categoryImageUpload.js";

const CATEGORIES_COLLECTION = "categories";
const PRODUCTS_COLLECTION = "products";
const INSPIRATION_GALLERY_COLLECTION = "inspiration_gallery";

function isDataImageString(s) {
  return typeof s === "string" && s.trim().startsWith("data:image/");
}

/** ~900k chars leaves headroom under Firestore's 1 MiB document limit. */
const MAX_IMAGECODE_CHARS = 900_000;

/**
 * Extracts Storage object path from a Firebase download URL (`.../v0/b/.../o/<encoded>...`).
 * Returns `null` if the URL is not a recognizable Firebase Storage URL.
 */
export function parseFirebaseStoragePathFromDownloadUrl(url) {
  const raw = String(url ?? "").trim();
  if (!raw) return null;
  try {
    const u = new URL(raw);
    if (!u.hostname.includes("firebasestorage.googleapis.com")) return null;
    const idx = u.pathname.indexOf("/o/");
    if (idx === -1) return null;
    const encoded = u.pathname.slice(idx + 3);
    return decodeURIComponent(encoded);
  } catch {
    return null;
  }
}

function blobToFile(blob, name = "image") {
  if (!(blob instanceof Blob)) {
    throw new TypeError("Expected Blob");
  }
  const type = blob.type && blob.type.startsWith("image/") ? blob.type : "image/jpeg";
  const safeName = /\.[a-z0-9]+$/i.test(name) ? name : `${name}.jpg`;
  return new File([blob], safeName, { type });
}

/**
 * Shared: one Firestore doc with optional `imageCode`, `imageUrl`, `storagePath` (categories, inspiration_gallery, etc.).
 */
async function migrateSingleImageFirestoreDoc(collectionName, docSnap, summary, log) {
  const id = docSnap.id;
  const data = docSnap.data() ?? {};
  const storagePath = typeof data.storagePath === "string" ? data.storagePath.trim() : "";
  const imageUrl = typeof data.imageUrl === "string" ? data.imageUrl.trim() : "";
  const hasImageCode = typeof data.imageCode === "string" && data.imageCode.length > 0;
  const hasLegacy = Boolean(storagePath || imageUrl);

  if (!hasLegacy) {
    if (hasImageCode) {
      log(`Skip ${collectionName}/${id}: already using imageCode only.`);
    } else {
      log(`Skip ${collectionName}/${id}: no storagePath, imageUrl, or imageCode.`);
    }
    summary.skipped += 1;
    return;
  }

  if (hasImageCode && hasLegacy) {
    log(`Processing ${collectionName}/${id}… (cleanup legacy fields only)`);
    await updateDoc(doc(db, collectionName, id), {
      imageUrl: deleteField(),
      storagePath: deleteField(),
    });
    summary.cleaned += 1;
    log(`Done: ${collectionName}/${id} — removed imageUrl/storagePath from Firestore.`);

    let pathToDelete = storagePath || null;
    if (!pathToDelete && imageUrl) {
      pathToDelete = parseFirebaseStoragePathFromDownloadUrl(imageUrl);
    }
    if (pathToDelete) {
      try {
        await deleteObject(ref(storage, pathToDelete));
        summary.storageDeleted += 1;
        log(`Deleted Storage file: ${pathToDelete}`);
      } catch (delErr) {
        log(
          `Warning (${collectionName}/${id}): could not delete Storage object "${pathToDelete}": ${
            delErr instanceof Error ? delErr.message : String(delErr)
          }`,
        );
      }
    } else if (imageUrl) {
      log(
        `Warning (${collectionName}/${id}): could not derive Storage path from imageUrl — delete manually if needed.`,
      );
    }
    return;
  }

  log(`Processing ${collectionName}/${id}…`);

  let blob;
  if (storagePath) {
    blob = await getBlob(ref(storage, storagePath));
  } else {
    const res = await fetch(imageUrl, { mode: "cors", credentials: "omit" });
    if (!res.ok) {
      throw new Error(`HTTP ${res.status} when fetching imageUrl`);
    }
    blob = await res.blob();
  }

  const file = await blobToFile(blob, storagePath ? storagePath.split("/").pop() : "from-url");
  const imageCode = await fileToBase64DataUrl(file);

  if (imageCode.length > MAX_IMAGECODE_CHARS) {
    throw new Error(
      `Compressed imageCode still too large (${imageCode.length} chars). Try a smaller source image.`,
    );
  }

  await updateDoc(doc(db, collectionName, id), {
    imageCode,
    imageUrl: deleteField(),
    storagePath: deleteField(),
  });

  summary.migrated += 1;
  log(`Done: ${collectionName}/${id} — Firestore updated with imageCode.`);

  if (storagePath) {
    try {
      await deleteObject(ref(storage, storagePath));
      summary.storageDeleted += 1;
      log(`Deleted Storage file: ${storagePath}`);
    } catch (delErr) {
      log(
        `Warning (${collectionName}/${id}): Firestore OK but Storage delete failed for "${storagePath}": ${
          delErr instanceof Error ? delErr.message : String(delErr)
        }`,
      );
    }
  } else {
    const parsed = parseFirebaseStoragePathFromDownloadUrl(imageUrl);
    if (parsed) {
      try {
        await deleteObject(ref(storage, parsed));
        summary.storageDeleted += 1;
        log(`Deleted Storage file (from URL): ${parsed}`);
      } catch (delErr) {
        log(
          `Warning (${collectionName}/${id}): could not delete Storage "${parsed}": ${
            delErr instanceof Error ? delErr.message : String(delErr)
          }`,
        );
      }
    } else {
      log(
        `Note (${collectionName}/${id}): imageUrl had no storagePath — skipped Storage delete (verify file is unused).`,
      );
    }
  }
}

function buildProductImagesList(data) {
  let images = Array.isArray(data.images) ? data.images.map((x) => ({ ...x })) : [];
  if (images.length === 0) {
    const urls = Array.isArray(data.imageUrls) ? data.imageUrls : [];
    const codes = Array.isArray(data.imageCodes) ? data.imageCodes : [];
    const n = Math.max(urls.length, codes.length);
    for (let i = 0; i < n; i += 1) {
      const u = urls[i] ?? "";
      const c = codes[i] ?? "";
      images.push({
        url: u || c,
        imageCode: c || u,
        storagePath: "",
      });
    }
  }
  return images;
}

/**
 * One-time migration: copy category images from Storage / URLs into Firestore `imageCode`,
 * remove legacy fields, then delete the Storage object when possible.
 *
 * @param {object} [options]
 * @param {(line: string) => void} [options.onLog] — also mirrored to `console.log`
 * @returns {Promise<{ total: number, migrated: number, cleaned: number, skipped: number, failed: number, storageDeleted: number }>}
 */
export async function runCategoryImageMigration(options = {}) {
  const { onLog } = options;
  const log = (line) => {
    console.log(line);
    if (typeof onLog === "function") onLog(line);
  };

  const summary = {
    total: 0,
    migrated: 0,
    cleaned: 0,
    skipped: 0,
    failed: 0,
    storageDeleted: 0,
  };

  const snap = await getDocs(collection(db, CATEGORIES_COLLECTION));
  summary.total = snap.size;

  for (const docSnap of snap.docs) {
    try {
      await migrateSingleImageFirestoreDoc(CATEGORIES_COLLECTION, docSnap, summary, log);
    } catch (err) {
      summary.failed += 1;
      log(`FAILED: ${CATEGORIES_COLLECTION}/${docSnap.id} — ${err instanceof Error ? err.message : String(err)}`);
    }
  }

  log(
    `Categories migration finished — total: ${summary.total}, migrated: ${summary.migrated}, cleaned: ${summary.cleaned}, skipped: ${summary.skipped}, failed: ${summary.failed}, storageDeleted: ${summary.storageDeleted}`,
  );
  return summary;
}

/**
 * Same as categories, for `inspiration_gallery` documents (single image fields).
 */
export async function runInspirationGalleryImageMigration(options = {}) {
  const { onLog } = options;
  const log = (line) => {
    console.log(line);
    if (typeof onLog === "function") onLog(line);
  };

  const summary = {
    total: 0,
    migrated: 0,
    cleaned: 0,
    skipped: 0,
    failed: 0,
    storageDeleted: 0,
  };

  const snap = await getDocs(collection(db, INSPIRATION_GALLERY_COLLECTION));
  summary.total = snap.size;

  for (const docSnap of snap.docs) {
    try {
      await migrateSingleImageFirestoreDoc(INSPIRATION_GALLERY_COLLECTION, docSnap, summary, log);
    } catch (err) {
      summary.failed += 1;
      log(
        `FAILED: ${INSPIRATION_GALLERY_COLLECTION}/${docSnap.id} — ${err instanceof Error ? err.message : String(err)}`,
      );
    }
  }

  log(
    `Inspiration gallery migration finished — total: ${summary.total}, migrated: ${summary.migrated}, cleaned: ${summary.cleaned}, skipped: ${summary.skipped}, failed: ${summary.failed}, storageDeleted: ${summary.storageDeleted}`,
  );
  return summary;
}

/**
 * Migrate **`products`** collection only. Mirrored rows in **`inspiration_gallery`** (same image, `productId` set)
 * are separate documents — run {@link runInspirationGalleryImageMigration} or use the admin “Run products + gallery”
 * flow which runs both.
 *
 * Each `images[]` slot (and flat `imageUrls`/`imageCodes` when `images` is empty) becomes compressed base64
 * `imageCode` / `url`; legacy `storagePath` removed; Storage objects deleted when possible.
 */
export async function runProductImageMigration(options = {}) {
  const { onLog } = options;
  const log = (line) => {
    console.log(line);
    if (typeof onLog === "function") onLog(line);
  };

  const summary = {
    total: 0,
    migrated: 0,
    cleaned: 0,
    skipped: 0,
    failed: 0,
    storageDeleted: 0,
  };

  const snap = await getDocs(collection(db, PRODUCTS_COLLECTION));
  summary.total = snap.size;

  for (const docSnap of snap.docs) {
    const id = docSnap.id;
    const data = docSnap.data() ?? {};

    try {
      const images = buildProductImagesList(data);
      if (images.length === 0) {
        log(`Skip ${PRODUCTS_COLLECTION}/${id}: no images.`);
        summary.skipped += 1;
        continue;
      }

      let anyMigrate = false;
      let anyCleanup = false;
      const newImages = [];
      const pathsToDelete = new Set();

      for (let i = 0; i < images.length; i += 1) {
        const img = images[i];
        const storagePath = typeof img.storagePath === "string" ? img.storagePath.trim() : "";
        const urlRaw =
          typeof img.url === "string"
            ? img.url.trim()
            : typeof img.imageUrl === "string"
              ? img.imageUrl.trim()
              : "";
        let imageCode = typeof img.imageCode === "string" ? img.imageCode.trim() : "";
        const hasData =
          isDataImageString(imageCode) || isDataImageString(urlRaw);
        const dataUri = isDataImageString(imageCode)
          ? imageCode
          : isDataImageString(urlRaw)
            ? urlRaw
            : "";
        const hasLegacyPath = Boolean(storagePath);
        const hasHttp = Boolean(urlRaw && /^https?:\/\//i.test(urlRaw));

        if (hasData && !hasLegacyPath && (!urlRaw || isDataImageString(urlRaw))) {
          const code = dataUri;
          newImages.push({
            ...img,
            imageCode: code,
            url: code,
            storagePath: "",
          });
          continue;
        }

        if (hasData && (hasLegacyPath || (urlRaw && !isDataImageString(urlRaw)))) {
          const code = dataUri;
          newImages.push({
            ...img,
            imageCode: code,
            url: code,
            storagePath: "",
          });
          anyCleanup = true;
          if (storagePath) pathsToDelete.add(storagePath);
          else if (urlRaw && hasHttp) {
            const p = parseFirebaseStoragePathFromDownloadUrl(urlRaw);
            if (p) pathsToDelete.add(p);
          }
          continue;
        }

        anyMigrate = true;
        let blob;
        if (storagePath) {
          blob = await getBlob(ref(storage, storagePath));
        } else if (hasHttp) {
          const res = await fetch(urlRaw, { mode: "cors", credentials: "omit" });
          if (!res.ok) throw new Error(`HTTP ${res.status} when fetching image (slot ${i})`);
          blob = await res.blob();
        } else {
          throw new Error(`No storagePath or http url for slot ${i}`);
        }

        const file = blobToFile(blob, storagePath ? storagePath.split("/").pop() : `slot-${i}.jpg`);
        imageCode = await fileToBase64DataUrl(file);
        if (imageCode.length > MAX_IMAGECODE_CHARS) {
          throw new Error(`Slot ${i}: compressed imageCode too large (${imageCode.length} chars)`);
        }

        newImages.push({
          imageCode,
          url: imageCode,
          storagePath: "",
          name: img.name ?? "",
          type: img.type ?? "image/jpeg",
          size: img.size ?? 0,
          external: Boolean(img.external),
          originalUrl: img.originalUrl ?? "",
        });

        if (storagePath) pathsToDelete.add(storagePath);
        else {
          const p = parseFirebaseStoragePathFromDownloadUrl(urlRaw);
          if (p) pathsToDelete.add(p);
        }
      }

      const allData =
        newImages.length > 0 &&
        newImages.every((s) => isDataImageString(s.imageCode || s.url));
      const hadLegacy =
        images.some(
          (s) =>
            (typeof s.storagePath === "string" && s.storagePath.trim()) ||
            (typeof s.url === "string" && s.url.trim() && !isDataImageString(s.url)) ||
            (typeof s.imageCode === "string" && s.imageCode.trim() && !isDataImageString(s.imageCode)),
        );

      if (!anyMigrate && !anyCleanup && allData && !hadLegacy) {
        log(`Skip ${PRODUCTS_COLLECTION}/${id}: already base64-only.`);
        summary.skipped += 1;
        continue;
      }

      const imageCodes = newImages.map((s) => s.imageCode || s.url).filter(Boolean);
      const imageUrls = [...imageCodes];

      const oldPrimary = String(data.primaryImageUrl ?? data.primaryImageCode ?? "").trim();
      let primaryCode = "";
      if (oldPrimary) {
        const idx = images.findIndex(
          (im) =>
            (im.url && oldPrimary === String(im.url).trim()) ||
            (im.imageCode && oldPrimary === String(im.imageCode).trim()),
        );
        if (idx >= 0 && newImages[idx]) {
          primaryCode = newImages[idx].imageCode || newImages[idx].url || "";
        }
      }
      if (!primaryCode) {
        primaryCode = newImages[0]?.imageCode || newImages[0]?.url || "";
      }

      await updateDoc(doc(db, PRODUCTS_COLLECTION, id), {
        images: newImages,
        imageCodes,
        imageUrls,
        primaryImageCode: primaryCode,
        primaryImageUrl: primaryCode,
        updatedAt: serverTimestamp(),
      });

      if (anyMigrate) summary.migrated += 1;
      else if (anyCleanup) summary.cleaned += 1;

      log(`Done: ${PRODUCTS_COLLECTION}/${id} — updated (${anyMigrate ? "migrated" : "cleanup"}).`);

      for (const p of pathsToDelete) {
        try {
          await deleteObject(ref(storage, p));
          summary.storageDeleted += 1;
          log(`Deleted Storage file: ${p}`);
        } catch (delErr) {
          log(
            `Warning (${id}): could not delete Storage "${p}": ${
              delErr instanceof Error ? delErr.message : String(delErr)
            }`,
          );
        }
      }
    } catch (err) {
      summary.failed += 1;
      log(`FAILED: ${PRODUCTS_COLLECTION}/${id} — ${err instanceof Error ? err.message : String(err)}`);
    }
  }

  log(
    `Products migration finished — total: ${summary.total}, migrated: ${summary.migrated}, cleaned: ${summary.cleaned}, skipped: ${summary.skipped}, failed: ${summary.failed}, storageDeleted: ${summary.storageDeleted}`,
  );
  return summary;
}
