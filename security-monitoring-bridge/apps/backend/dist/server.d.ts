import { Application } from 'express';
declare const app: Application;
declare const db: FirebaseFirestore.Firestore;
declare const supabase: import("@supabase/supabase-js").SupabaseClient<any, "public", "public", any, any> | null;
declare const redis: import("redis").RedisClientType;
export declare const startServer: () => Promise<void>;
export default app;
export { db, supabase, redis };
//# sourceMappingURL=server.d.ts.map