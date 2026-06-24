// Debug script to test Firebase permissions
import { initializeApp } from 'firebase/app';
import { getFirestore, collection, getDocs, query, limit } from 'firebase/firestore';

const firebaseConfig = {
  apiKey: "AIzaSyBXZGXWJgIvpFjNcbnLi0WOICQGdgzXJgM",
  authDomain: "get-estimates-pk.firebaseapp.com",
  projectId: "get-estimates-pk",
  storageBucket: "get-estimates-pk.firebasestorage.app",
  messagingSenderId: "420021739984",
  appId: "1:420021739984:web:01f0fb886036a1501a99d5"
};

const app = initializeApp(firebaseConfig);
const db = getFirestore(app);

async function testCollectionAccess() {
  console.log('Testing Firebase collection access...');
  
  try {
    // Test product_drafts collection
    console.log('Testing product_drafts collection...');
    const draftsQuery = query(collection(db, 'product_drafts'), limit(5));
    const draftsSnapshot = await getDocs(draftsQuery);
    console.log(`product_drafts: Found ${draftsSnapshot.size} documents`);
    draftsSnapshot.forEach(doc => {
      console.log(`- Document ID: ${doc.id}`, doc.data());
    });
  } catch (error) {
    console.error('Error accessing product_drafts:', error);
  }

  try {
    // Test inspiration_gallery collection
    console.log('Testing inspiration_gallery collection...');
    const galleryQuery = query(collection(db, 'inspiration_gallery'), limit(5));
    const gallerySnapshot = await getDocs(galleryQuery);
    console.log(`inspiration_gallery: Found ${gallerySnapshot.size} documents`);
    gallerySnapshot.forEach(doc => {
      console.log(`- Document ID: ${doc.id}`, doc.data());
    });
  } catch (error) {
    console.error('Error accessing inspiration_gallery:', error);
  }
}

// Run the test
testCollectionAccess().catch(console.error);