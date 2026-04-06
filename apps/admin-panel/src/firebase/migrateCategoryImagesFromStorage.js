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
    const id = docSnap.id;
    const data = docSnap.data() ?? {};
    const storagePath = typeof data.storagePath === "string" ? data.storagePath.trim() : "";
    const imageUrl = typeof data.imageUrl === "string" ? data.imageUrl.trim() : "";
    const hasImageCode = typeof data.imageCode === "string" && data.imageCode.length > 0;
    const hasLegacy = Boolean(storagePath || imageUrl);

    try {
      if (!hasLegacy) {
        if (hasImageCode) {
          log(`Skip ${id}: already using imageCode only.`);
        } else {
          log(`Skip ${id}: no storagePath, imageUrl, or imageCode.`);
        }
        summary.skipped += 1;
        continue;
      }

      if (hasImageCode && hasLegacy) {
        log(`Processing category: ${id}… (cleanup legacy fields only)`);
        await updateDoc(doc(db, CATEGORIES_COLLECTION, id), {
          imageUrl: deleteField(),
          storagePath: deleteField(),
        });
        summary.cleaned += 1;
        log(`Done: ${id} — removed imageUrl/storagePath from Firestore.`);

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
              `Warning (${id}): could not delete Storage object "${pathToDelete}": ${
                delErr instanceof Error ? delErr.message : String(delErr)
              }`,
            );
          }
        } else if (imageUrl) {
          log(`Warning (${id}): could not derive Storage path from imageUrl — delete manually if needed.`);
        }
        continue;
      }

      log(`Processing category: ${id}…`);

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

      await updateDoc(doc(db, CATEGORIES_COLLECTION, id), {
        imageCode,
        imageUrl: deleteField(),
        storagePath: deleteField(),
      });

      summary.migrated += 1;
      log(`Done: ${id} — Firestore updated with imageCode.`);

      if (storagePath) {
        try {
          await deleteObject(ref(storage, storagePath));
          summary.storageDeleted += 1;
          log(`Deleted Storage file: ${storagePath}`);
        } catch (delErr) {
          log(
            `Warning (${id}): Firestore OK but Storage delete failed for "${storagePath}": ${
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
              `Warning (${id}): could not delete Storage "${parsed}": ${
                delErr instanceof Error ? delErr.message : String(delErr)
              }`,
            );
          }
        } else {
          log(
            `Note (${id}): imageUrl had no storagePath — skipped Storage delete (verify file is unused).`,
          );
        }
      }
    } catch (err) {
      summary.failed += 1;
      log(`FAILED: ${id} — ${err instanceof Error ? err.message : String(err)}`);
    }
  }

  log(
    `Migration finished — total: ${summary.total}, migrated: ${summary.migrated}, cleaned: ${summary.cleaned}, skipped: ${summary.skipped}, failed: ${summary.failed}, storageDeleted: ${summary.storageDeleted}`,
  );
  return summary;
}
