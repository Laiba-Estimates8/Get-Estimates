/** Publish complete, hydrated pages before requesting the next cursor. */
export async function loadGalleryProgressively(fetchPage, { onBatch, isCancelled = () => false } = {}) {
  let cursor = null;
  let firstPage = true;
  while (!isCancelled()) {
    const page = await fetchPage({ cursor, pageSize: firstPage ? 1000 : 120 });
    if (isCancelled()) return;
    onBatch?.(page.items, { firstPage, hasMore: page.hasMore });
    if (!page.hasMore) return;
    if (!page.cursor || page.cursor === cursor) {
      throw new Error("Gallery pagination did not advance.");
    }
    cursor = page.cursor;
    firstPage = false;
  }
}
