// Scoped deployment entrypoint: excludes unrelated workflows and their secrets.
import * as admin from "firebase-admin";
admin.initializeApp();
export {listInspirationFeed, syncInspirationFeedFromGallery,
  syncInspirationFeedFromProduct, backfillInspirationFeed} from "./inspiration_feed";
