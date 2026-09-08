import * as admin from "firebase-admin";

// Scoped catalog deployments must not resolve unrelated OTP/webhook secrets.
admin.initializeApp();
export {uploadCatalogDraftMedia} from "./catalog_draft_media";
export {syncInspirationFeedFromGallery, syncInspirationFeedFromProduct} from "./inspiration_feed";
