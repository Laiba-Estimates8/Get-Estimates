const DERIVATIVE_SEGMENT = "/thumbnails/";
const DERIVATIVE_SUFFIX = /_(400x400|960x640)\.(webp|jpe?g)$/i;

export type InspirationDerivativeSize = "400x400" | "960x640";

export interface InspirationDerivativeIdentity {
  originalDir: string;
  originalStem: string;
  size: InspirationDerivativeSize;
  mimeType: "image/webp" | "image/jpeg";
}

export function parseInspirationDerivativePath(
  path: string,
): InspirationDerivativeIdentity | null {
  const index = path.lastIndexOf(DERIVATIVE_SEGMENT);
  if (index === -1) return null;
  const originalDir = path.slice(0, index);
  const filename = path.slice(index + DERIVATIVE_SEGMENT.length);
  const match = filename.match(DERIVATIVE_SUFFIX);
  const size = match?.[1];
  const extension = match?.[2]?.toLowerCase();
  const originalStem = filename.replace(DERIVATIVE_SUFFIX, "");
  if (!originalDir || !originalStem ||
      (size !== "400x400" && size !== "960x640") || !extension) {
    return null;
  }
  return {
    originalDir,
    originalStem,
    size,
    mimeType: extension === "webp" ? "image/webp" : "image/jpeg",
  };
}
