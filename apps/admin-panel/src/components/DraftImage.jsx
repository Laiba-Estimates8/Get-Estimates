import { useEffect, useState } from "react";
import { getBlob, ref } from "firebase/storage";
import { storage } from "../firebase/config";

// Draft objects have no bearer download token. Only an authenticated reviewer
// may resolve them until the corresponding catalog publication is active.
export default function DraftImage({ src, alt = "", ...props }) {
  const [resolved, setResolved] = useState(null);
  const protectedImage = typeof src === "string" && src.includes("catalog_draft_media%2F");
  useEffect(() => {
    if (!protectedImage) return;
    let disposed = false;
    let objectUrl;
    getBlob(ref(storage, src), 25 * 1024 * 1024).then((blob) => {
      if (disposed) return;
      objectUrl = URL.createObjectURL(blob);
      setResolved({ source: src, url: objectUrl });
    }).catch(() => {
      if (!disposed) setResolved({ source: src, url: null });
    });
    return () => {
      disposed = true;
      if (objectUrl) URL.revokeObjectURL(objectUrl);
    };
  }, [src, protectedImage]);
  return <img {...props} alt={alt} src={protectedImage ? (resolved?.source === src ? resolved.url : undefined) : src} />;
}
