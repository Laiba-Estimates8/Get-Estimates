function readEnv(name) {
  return import.meta.env?.[name]?.toString().trim() ?? "";
}

function getFirebaseConfig() {
  const projectId = readEnv("VITE_FIREBASE_PROJECT_ID");
  const apiKey = readEnv("VITE_FIREBASE_WEB_API_KEY");

  if (!projectId || !apiKey) {
    throw new Error("Firebase form storage is not configured.");
  }

  return { projectId, apiKey };
}

async function createFirestoreDocument(collectionId, payload) {
  const { projectId, apiKey } = getFirebaseConfig();
  const response = await fetch(
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/${collectionId}?key=${apiKey}`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        fields: Object.fromEntries(
          Object.entries(payload).map(([key, value]) => [
            key,
            { stringValue: value == null ? "" : String(value) },
          ]),
        ),
      }),
    },
  );

  if (!response.ok) {
    throw new Error(`Firestore returned ${response.status} while saving the form.`);
  }

  return response.json();
}

export function submitContactLead(formData) {
  return createFirestoreDocument("contact_submissions", {
    ...formData,
    source: "website_contact_form",
    submittedAt: new Date().toISOString(),
  });
}

export function submitNewsletterLead(email) {
  return createFirestoreDocument("newsletter_subscribers", {
    email,
    source: "website_newsletter_form",
    submittedAt: new Date().toISOString(),
    status: "subscribed",
  });
}
