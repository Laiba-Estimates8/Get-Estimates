export async function collectAllFirestorePages(fetchPage, pageSize = 500) {
  const normalizedPageSize = Math.max(1, Math.floor(Number(pageSize) || 500));
  const documents = [];
  let cursor = null;

  while (true) {
    const page = await fetchPage({ cursor, pageSize: normalizedPageSize });
    const pageDocuments = Array.isArray(page?.docs) ? page.docs : [];
    if (!pageDocuments.length) break;

    documents.push(...pageDocuments);
    if (pageDocuments.length < normalizedPageSize) break;

    const nextCursor = pageDocuments[pageDocuments.length - 1];
    if (!nextCursor || nextCursor === cursor) {
      throw new Error("Firestore pagination did not advance.");
    }
    cursor = nextCursor;
  }

  return documents;
}
