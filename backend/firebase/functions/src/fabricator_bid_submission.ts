import * as admin from "firebase-admin";
import * as functions from "firebase-functions/v1";
import {createHash} from "node:crypto";
import {isProfessionalAccountRestricted} from "./professional_visibility";

import {resolveFabricatorType} from "./bid_project_taxonomy";
import {assertFabricatorMarketplaceAccess, canAccessFabricatorMarketplace, requireVerifiedApp} from "./fabricator_access_policy";

if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();

function trimOrEmpty(value: unknown): string {
  return typeof value === "string" ? value.trim() : "";
}

function normalizeCity(value: unknown): string {
  return trimOrEmpty(value).toUpperCase().replace(/\s+/g, " ");
}

function cityFromData(data: Record<string, unknown>): string {
  const homeownerCityNormalized = trimOrEmpty(data.homeownerCityNormalized);
  if (homeownerCityNormalized) {
    return homeownerCityNormalized;
  }

  for (const key of ["homeownerCity", "city", "location", "address", "businessAddress", "businessLocation"]) {
    const value = trimOrEmpty(data[key]);
    if (value) {
      return normalizeCity(value);
    }
  }

  return "";
}

function toMillis(value: unknown): number | null {
  if (value instanceof admin.firestore.Timestamp) {
    return value.toMillis();
  }
  if (value instanceof Date) {
    return value.getTime();
  }
  return null;
}

function isOpenBidProject(data: Record<string, unknown>, now: Date): boolean {
  const acceptedResponseId = trimOrEmpty(data.acceptedResponseId);
  if (acceptedResponseId) {
    return false;
  }

  const status = trimOrEmpty(data.status).toLowerCase() || "live";
  if (status === "closed" || status === "cancelled") {
    return false;
  }

  const expiresAtMillis = toMillis(data.expiresAt);
  if (expiresAtMillis !== null && expiresAtMillis <= now.getTime()) {
    return false;
  }

  return true;
}

function submittedBidStatusFromProject(
  projectData: Record<string, unknown>,
  responseDocId: string,
  responseData: Record<string, unknown>,
): string {
  const acceptedResponseId = trimOrEmpty(projectData.acceptedResponseId);
  const homeownerDecision = trimOrEmpty(responseData.homeownerDecision).toLowerCase();
  if (acceptedResponseId && acceptedResponseId === responseDocId) {
    return "Accepted";
  }
  if (homeownerDecision === "rejected") {
    return "Rejected";
  }
  if (acceptedResponseId && acceptedResponseId !== responseDocId) {
    return "Rejected";
  }
  return "Pending";
}

function bidBudgetPkr(data: Record<string, unknown>): number {
  const payload = data.estimatePayload;
  if (payload && typeof payload === "object" && !Array.isArray(payload)) {
    const estimatePayload = payload as Record<string, unknown>;
    if (typeof estimatePayload.budgetPkr === "number") {
      return Math.round(estimatePayload.budgetPkr);
    }
    if (typeof estimatePayload.totalBudget === "number") {
      return Math.round(estimatePayload.totalBudget);
    }
  }

  return typeof data.estimatedAmountByApp === "number" ?
    Math.round(data.estimatedAmountByApp) :
    0;
}

function ensureAuthenticatedCaller(
  context: functions.https.CallableContext,
): string {
  const uid = trimOrEmpty(context.auth?.uid);
  if (!uid) {
    throw new functions.https.HttpsError(
      "unauthenticated",
      "You must be signed in to continue.",
    );
  }
  return uid;
}

async function loadAccessProfile(uid: string): Promise<{
  userData: Record<string, unknown>;
  fabricatorData: Record<string, unknown>;
  cityNormalized: string;
  tradeType: string;
}> {
  const [userSnap, fabricatorSnap] = await Promise.all([
    db.collection("users").doc(uid).get(),
    db.collection("fabricators").doc(uid).get(),
  ]);

  const userData = (userSnap.data() || {}) as Record<string, unknown>;
  const fabricatorData = (fabricatorSnap.data() || {}) as Record<string, unknown>;

  return {
    userData,
    fabricatorData,
    cityNormalized: cityFromData(userData) || cityFromData(fabricatorData),
    tradeType: resolveFabricatorType(userData) || resolveFabricatorType(fabricatorData),
  };
}

async function loadProject(projectId: string): Promise<Record<string, unknown>> {
  const projectSnap = await db.collection("bid_projects").doc(projectId).get();
  if (!projectSnap.exists) {
    throw new functions.https.HttpsError(
      "not-found",
      "Project not found.",
    );
  }

  return (projectSnap.data() || {}) as Record<string, unknown>;
}

async function loadProjectCityNormalized(
  projectData: Record<string, unknown>,
): Promise<string> {
  const direct = cityFromData(projectData);
  if (direct) {
    return direct;
  }

  const homeownerId = trimOrEmpty(projectData.homeownerId);
  if (!homeownerId) {
    return "";
  }

  const homeownerSnap = await db.collection("users").doc(homeownerId).get();
  const homeownerData = (homeownerSnap.data() || {}) as Record<string, unknown>;
  return cityFromData(homeownerData);
}

async function loadExistingResponse(
  projectId: string,
  vendorUid: string,
): Promise<{id: string; data: Record<string, unknown>} | null> {
  const direct = await db
    .collection("bid_projects")
    .doc(projectId)
    .collection("responses")
    .doc(vendorUid)
    .get();
  if (direct.exists) {
    return {
      id: direct.id,
      data: (direct.data() || {}) as Record<string, unknown>,
    };
  }

  const query = await db
    .collection("bid_projects")
    .doc(projectId)
    .collection("responses")
    .where("vendorId", "==", vendorUid)
    .limit(1)
    .get();

  if (query.empty) {
    return null;
  }

  const doc = query.docs[0]!;
  return {
    id: doc.id,
    data: (doc.data() || {}) as Record<string, unknown>,
  };
}

async function assertVendorCanAccessProject(
  uid: string,
  projectData: Record<string, unknown>,
): Promise<{
  cityNormalized: string;
  projectCityNormalized: string;
}> {
  const accessProfile = await loadAccessProfile(uid);
  if (!accessProfile.cityNormalized) {
    throw new functions.https.HttpsError(
      "failed-precondition",
      "Your city is missing from your fabricator profile.",
    );
  }

  if (!accessProfile.tradeType) {
    throw new functions.https.HttpsError(
      "failed-precondition",
      "Your fabricator trade is missing from your profile.",
    );
  }

  if (trimOrEmpty(projectData.source) === "fabricator_app") {
    throw new functions.https.HttpsError(
      "permission-denied",
      "This project is not available for bidding.",
    );
  }

  if (trimOrEmpty(projectData.homeownerId) === uid) {
    throw new functions.https.HttpsError(
      "permission-denied",
      "You cannot bid on your own project.",
    );
  }

  const projectTradeType = resolveFabricatorType(projectData);
  if (!projectTradeType || projectTradeType !== accessProfile.tradeType) {
    throw new functions.https.HttpsError(
      "permission-denied",
      "This project is not available for your trade.",
    );
  }

  const projectCityNormalized = await loadProjectCityNormalized(projectData);
  if (
    !projectCityNormalized ||
    projectCityNormalized !== accessProfile.cityNormalized
  ) {
    throw new functions.https.HttpsError(
      "permission-denied",
      "This project is only available in your city.",
    );
  }

  return {
    cityNormalized: accessProfile.cityNormalized,
    projectCityNormalized,
  };
}

async function assertVendorCanAccessProjectForChat(
  uid: string,
  projectId: string,
  projectData: Record<string, unknown>,
): Promise<void> {
  const existingResponse = await loadExistingResponse(projectId, uid);
  if (existingResponse !== null) {
    return;
  }
  await assertVendorCanAccessProject(uid, projectData);
}

async function assertHomeownerCanAccessProjectForChat(
  uid: string,
  projectId: string,
  vendorId: string,
  projectData: Record<string, unknown>,
): Promise<void> {
  if (trimOrEmpty(projectData.homeownerId) !== uid) {
    throw new functions.https.HttpsError(
      "permission-denied",
      "This chat is not available for the current homeowner.",
    );
  }
  const existingResponse = await loadExistingResponse(projectId, vendorId);
  if (existingResponse === null) {
    throw new functions.https.HttpsError(
      "not-found",
      "Fabricator response not found for this project.",
    );
  }
}

function materialSpecFromPayload(
  payload: Record<string, unknown>,
): string {
  const material = trimOrEmpty(payload.material) || trimOrEmpty(payload.materialLabel);
  return material || "—";
}

function windowsLine(scope: string, payload: Record<string, unknown>): string {
  if (scope === "windows") {
    const count = payload.panelCount ?? payload.windowCount;
    if (typeof count === "number") {
      return `${Math.round(count)} windows`;
    }
  }
  return scope || "Estimate";
}

function sizeLine(payload: Record<string, unknown>): string {
  const width = payload.width ?? payload.length;
  const height = payload.height;
  if (width !== undefined && height !== undefined) {
    return `${width} × ${height}`;
  }
  return "—";
}

function quantityLine(scope: string, payload: Record<string, unknown>): string {
  if (scope === "windows") {
    const count = payload.panelCount ?? payload.windowCount;
    if (typeof count === "number") {
      return `${Math.round(count)} windows`;
    }
  }
  return "—";
}

function mapExistingResponse(
  existingResponse: {id: string; data: Record<string, unknown>} | null,
): Record<string, unknown> | null {
  if (existingResponse === null) {
    return null;
  }

  const data = existingResponse.data;
  return {
    responseDocId: existingResponse.id,
    vendorId: trimOrEmpty(data.vendorId),
    vendorName: trimOrEmpty(data.vendorName) || "Fabricator",
    companyName: trimOrEmpty(data.companyName) || trimOrEmpty(data.businessName) || trimOrEmpty(data.vendorCompany) || "—",
    quotationAmount: typeof data.quotationAmount === "number" ? Math.round(data.quotationAmount) : 0,
    customerBudget: typeof data.customerBudget === "number" ? Math.round(data.customerBudget) : 0,
    differenceValue: typeof data.differenceValue === "number" ? Math.round(data.differenceValue) : 0,
    differencePercent: typeof data.differencePercent === "number" ? data.differencePercent : 0,
    proposalText: trimOrEmpty(data.proposalText),
    status: trimOrEmpty(data.status) || "Submitted",
    createdAtMillis: toMillis(data.createdAt),
    updatedAtMillis: toMillis(data.updatedAt),
    homeownerDecision: trimOrEmpty(data.homeownerDecision),
  };
}

async function persistBidChatMessage({
  bidProjectId,
  vendorId,
  projectData,
  lastMessage,
  lastMessageType,
  lastSenderId,
  operationId,
  text,
  imageBase64,
  imageMime,
}: {
  bidProjectId: string;
  vendorId: string;
  projectData: Record<string, unknown>;
  lastMessage: string;
  lastMessageType: string;
  lastSenderId: string;
  operationId: string;
  text: string;
  imageBase64: string;
  imageMime: string;
}): Promise<void> {
  if (!/^[A-Za-z0-9_-]{12,128}$/.test(operationId)) {
    throw new functions.https.HttpsError("invalid-argument", "A stable message operation ID is required. Update the app and try again.");
  }
  if (text.length > 16000 || imageBase64.length > 800000 || !["text", "image"].includes(lastMessageType)) {
    throw new functions.https.HttpsError("invalid-argument", "Message payload is invalid.");
  }
  const title = trimOrEmpty(projectData.projectTitle) ||
    trimOrEmpty(projectData.scope) ||
    "Project";
  const homeownerId = trimOrEmpty(projectData.homeownerId);
  const homeownerName = trimOrEmpty(projectData.homeownerName) || "Customer";

  const chatRef = db
    .collection("bid_projects")
    .doc(bidProjectId)
    .collection("vendor_chats")
    .doc(vendorId);
  const messageRef = chatRef.collection("messages").doc(createHash("sha256").update(`${lastSenderId}:${operationId}`).digest("hex"));
  const fingerprint = createHash("sha256").update(JSON.stringify([text, lastMessageType, imageBase64, imageMime])).digest("hex");
  await db.runTransaction(async (transaction) => {
    const [message, chat, project, user, verification, outbound, inbound] = await transaction.getAll(
      messageRef, chatRef, db.collection("bid_projects").doc(bidProjectId),
      db.collection("users").doc(lastSenderId), db.collection("fabricators_verification").doc(lastSenderId),
      db.collection("user_blocks").doc(`${vendorId}_${homeownerId}`),
      db.collection("user_blocks").doc(`${homeownerId}_${vendorId}`),
    );
    if (!project.exists || project.data()?.homeownerId !== homeownerId ||
        (lastSenderId !== vendorId && lastSenderId !== homeownerId) ||
        isProfessionalAccountRestricted(user.data()?.accountStatus) || outbound.exists || inbound.exists ||
        (lastSenderId === vendorId && !canAccessFabricatorMarketplace(user.data() ?? {}, verification.data() ?? {}))) {
      throw new functions.https.HttpsError("permission-denied", "Messages are disabled for this account or conversation.");
    }
    if (message.exists) {
      if (message.data()?.payloadFingerprint !== fingerprint) {
        throw new functions.https.HttpsError("already-exists", "This message operation already contains different content.");
      }
      if (chat.exists) return;
    } else {
      transaction.create(messageRef, {
        senderId: lastSenderId, text, messageType: lastMessageType,
        ...(imageBase64 ? {imageBase64} : {}), ...(imageMime ? {imageMime} : {}),
        payloadFingerprint: fingerprint, createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
    transaction.set(chatRef, {
      bidProjectId,
      homeownerId,
      homeownerName,
      vendorId,
      projectTitle: title,
      lastMessage,
      lastMessageType,
      lastMessageAt: admin.firestore.FieldValue.serverTimestamp(),
      lastSenderId,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});
  });
}

export const getFabricatorBidProjectContext = functions.https.onCall(
  async (data, context) => {
    const uid = ensureAuthenticatedCaller(context);
    requireVerifiedApp(context);
    await assertFabricatorMarketplaceAccess(uid);
    const projectId = trimOrEmpty(data?.projectId);
    if (!projectId) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "projectId is required.",
      );
    }

    const projectData = await loadProject(projectId);
    const existingResponse = await loadExistingResponse(projectId, uid);
    const hasExistingResponse = existingResponse !== null;

    if (!hasExistingResponse && !isOpenBidProject(projectData, new Date())) {
      throw new functions.https.HttpsError(
        "permission-denied",
        "This project is no longer open for bidding.",
      );
    }

    await assertVendorCanAccessProject(uid, projectData);

    const scope = trimOrEmpty(projectData.scope);
    const payload = (projectData.estimatePayload &&
        typeof projectData.estimatePayload === "object" &&
        !Array.isArray(projectData.estimatePayload)) ?
      projectData.estimatePayload as Record<string, unknown> :
      {};

    const title = trimOrEmpty(projectData.projectTitle) || scope || "Project";

    return {
      projectId,
      projectTitle: title,
      customerName: trimOrEmpty(projectData.homeownerName) || "—",
      windowsText: windowsLine(scope, payload),
      sizeText: sizeLine(payload),
      quantityText: quantityLine(scope, payload),
      frameSpec: trimOrEmpty(payload.frameColor) || trimOrEmpty(payload.frame) || "—",
      openableSpec: trimOrEmpty(payload.openableType) || trimOrEmpty(payload.openable) || "—",
      materialSpec: materialSpecFromPayload(payload),
      customerBudgetPkr: bidBudgetPkr(projectData),
      projectData: JSON.parse(JSON.stringify(projectData)),
      existingResponse: mapExistingResponse(existingResponse),
    };
  },
);

export const submitFabricatorBid = functions.https.onCall(
  async (data, context) => {
    const uid = ensureAuthenticatedCaller(context);
    requireVerifiedApp(context);
    await assertFabricatorMarketplaceAccess(uid);
    const projectId = trimOrEmpty(data?.projectId);
    const customerBudget = typeof data?.customerBudget === "number" ?
      Math.round(data.customerBudget) :
      0;
    const quotationAmount = typeof data?.quotationAmount === "number" ?
      Math.round(data.quotationAmount) :
      0;
    const proposalText = trimOrEmpty(data?.proposalText);
    const clientOperationId = trimOrEmpty(data?.clientOperationId)
      .replace(/[^a-zA-Z0-9_-]/g, "")
      .slice(0, 96);

    if (!projectId) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "projectId is required.",
      );
    }
    if (!Number.isFinite(quotationAmount) || quotationAmount <= 0 || !Number.isFinite(customerBudget)) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "Please enter a valid quoted price.",
      );
    }
    if (!proposalText) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "Proposal description is required.",
      );
    }
    if (clientOperationId.length < 12) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "A valid client operation id is required.",
      );
    }

    const existingResponse = await loadExistingResponse(projectId, uid);
    if (existingResponse !== null) {
      if (trimOrEmpty(existingResponse.data.clientOperationId) !== clientOperationId) {
        throw new functions.https.HttpsError(
          "already-exists",
          "You already submitted a bid for this project.",
        );
      }
    }

    const projectData = await loadProject(projectId);
    if (!existingResponse && !isOpenBidProject(projectData, new Date())) {
      throw new functions.https.HttpsError(
        "failed-precondition",
        "This project is no longer open for bidding.",
      );
    }

    await assertVendorCanAccessProject(uid, projectData);

    const [userSnap, fabricatorSnap] = await Promise.all([
      db.collection("users").doc(uid).get(),
      db.collection("fabricators").doc(uid).get(),
    ]);
    const userData = (userSnap.data() || {}) as Record<string, unknown>;
    const fabricatorData = (fabricatorSnap.data() || {}) as Record<string, unknown>;

    const vendorName = trimOrEmpty(userData.fullName) ||
      trimOrEmpty(userData.name) ||
      trimOrEmpty(fabricatorData.fullName) ||
      trimOrEmpty(fabricatorData.name) ||
      "Fabricator";
    const companyName = trimOrEmpty(fabricatorData.companyName) ||
      trimOrEmpty(fabricatorData.businessName) ||
      trimOrEmpty(fabricatorData.companyPersonName);
    const photoUrl = trimOrEmpty(userData.photoUrl) ||
      trimOrEmpty(userData.profileImageUrl) ||
      trimOrEmpty(fabricatorData.photoUrl) ||
      trimOrEmpty(fabricatorData.profileImageUrl);
    const differenceValue = quotationAmount - customerBudget;
    const differencePercent = customerBudget === 0 ?
      0 :
      (differenceValue / customerBudget) * 100;

    const responseRef = db
      .collection("bid_projects")
      .doc(projectId)
      .collection("responses")
      .doc(existingResponse?.id ?? uid);
    const projectRef = db.collection("bid_projects").doc(projectId);
    const chatRef = projectRef.collection("vendor_chats").doc(uid);

    const idempotentReplay = await db.runTransaction(async (transaction) => {
      const [current, project, chat, user, verification, fabricator] = await transaction.getAll(
        responseRef, projectRef, chatRef, db.collection("users").doc(uid),
        db.collection("fabricators_verification").doc(uid),
        db.collection("fabricators").doc(uid),
      );
      if (!canAccessFabricatorMarketplace(user.data() ?? {}, verification.data() ?? {})) {
        throw new functions.https.HttpsError("permission-denied", "An approved fabricator account is required.");
      }
      const latestProject = project.data() ?? {};
      const replay = current.exists && trimOrEmpty(current.data()?.clientOperationId) === clientOperationId;
      if (current.exists) {
        if (!replay) {
          throw new functions.https.HttpsError(
            "already-exists",
            "You already submitted a bid for this project.",
          );
        }
      } else if (!project.exists || !isOpenBidProject(latestProject, new Date())) {
        throw new functions.https.HttpsError("failed-precondition", "This project is no longer open for bidding.");
      }
      if (!replay) {
        const currentUser = user.data() ?? {};
        const currentFabricator = fabricator.data() ?? {};
        const homeownerId = trimOrEmpty(latestProject.homeownerId);
        if (!homeownerId) throw new functions.https.HttpsError("failed-precondition", "Project owner is missing.");
        const homeowner = await transaction.get(db.collection("users").doc(homeownerId));
        const projectCity = cityFromData(latestProject) || cityFromData(homeowner.data() ?? {});
        const vendorCity = cityFromData(currentUser) || cityFromData(currentFabricator);
        const vendorTrade = resolveFabricatorType(currentUser) || resolveFabricatorType(currentFabricator);
        if (latestProject.source === "fabricator_app" || latestProject.homeownerId === uid ||
            !projectCity || projectCity !== vendorCity || !vendorTrade || vendorTrade !== resolveFabricatorType(latestProject)) {
          throw new functions.https.HttpsError("permission-denied", "This project is not available for your profile.");
        }
      }
      if (!replay) transaction.create(responseRef, {
        vendorId: uid,
        vendorName,
        companyName,
        photoUrl,
        quotationAmount,
        customerBudget,
        differenceValue,
        differencePercent,
        proposalText,
        status: "Submitted",
        homeownerDecision: "",
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        source: "fabricator_app",
        clientOperationId,
      });
      // Repair historical partial commits without overwriting newer chat messages.
      if (!chat.exists) transaction.create(chatRef, {
        bidProjectId: projectId,
        homeownerId: trimOrEmpty(latestProject.homeownerId),
        homeownerName: trimOrEmpty(latestProject.homeownerName) || "Customer",
        vendorId: uid,
        projectTitle: trimOrEmpty(latestProject.projectTitle) || trimOrEmpty(latestProject.scope) || "Project",
        lastMessage: `Bid submitted: PKR ${Number(current.data()?.quotationAmount ?? quotationAmount).toLocaleString("en-PK")}`,
        lastMessageType: "system_bid",
        lastMessageAt: current.data()?.createdAt ?? admin.firestore.FieldValue.serverTimestamp(),
        lastSenderId: uid,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      return replay;
    });

    if (idempotentReplay) {
      return {ok: true, idempotentReplay: true};
    }

    functions.logger.info("submitFabricatorBid", {
      projectId,
      uid,
      quotationAmount,
    });

    return {
      ok: true,
    };
  },
);

export const listFabricatorSubmittedBidProjects = functions.https.onCall(
  async (_data, context) => {
    const uid = ensureAuthenticatedCaller(context);
    const responseQuery = await db
      .collectionGroup("responses")
      .where("vendorId", "==", uid)
      .orderBy("createdAt", "desc")
      .get();

    const latestByProject = new Map<string, {
      responseDocId: string;
      responseData: Record<string, unknown>;
      createdAtMillis: number;
    }>();

    for (const doc of responseQuery.docs) {
      const projectRef = doc.ref.parent.parent;
      if (!projectRef) {
        continue;
      }
      const projectId = projectRef.id;
      const responseData = (doc.data() || {}) as Record<string, unknown>;
      const createdAtMillis = toMillis(responseData.createdAt) || 0;
      const previous = latestByProject.get(projectId);
      if (!previous || createdAtMillis >= previous.createdAtMillis) {
        latestByProject.set(projectId, {
          responseDocId: doc.id,
          responseData,
          createdAtMillis,
        });
      }
    }

    const rows: Array<Record<string, unknown>> = [];
    for (const [projectId, responseEntry] of latestByProject.entries()) {
      const projectData = await loadProject(projectId);
      if (trimOrEmpty(projectData.source) === "fabricator_app") {
        continue;
      }

      const payload = (projectData.estimatePayload &&
        typeof projectData.estimatePayload === "object" &&
        !Array.isArray(projectData.estimatePayload)) ?
        projectData.estimatePayload as Record<string, unknown> :
        {};
      const scope = trimOrEmpty(projectData.scope);
      const projectTitle = trimOrEmpty(projectData.projectTitle) || scope || "Project";
      const homeownerName = trimOrEmpty(projectData.homeownerName) || "Customer";
      const quotationAmount = typeof responseEntry.responseData.quotationAmount === "number" ?
        Math.round(responseEntry.responseData.quotationAmount as number) :
        0;

      rows.push({
        projectId,
        projectTitle,
        homeownerName,
        scope,
        estimatePayload: payload,
        estimatedAmountByApp: bidBudgetPkr(projectData),
        createdAtMillis: toMillis(projectData.createdAt) || 0,
        responseDocId: responseEntry.responseDocId,
        responseCreatedAtMillis: responseEntry.createdAtMillis,
        homeownerDecision: trimOrEmpty(responseEntry.responseData.homeownerDecision),
        quotationAmount,
        status: submittedBidStatusFromProject(
          projectData,
          responseEntry.responseDocId,
          responseEntry.responseData,
        ),
      });
    }

    rows.sort((a, b) =>
      (typeof b.responseCreatedAtMillis === "number" ? b.responseCreatedAtMillis as number : 0) -
      (typeof a.responseCreatedAtMillis === "number" ? a.responseCreatedAtMillis as number : 0),
    );

    functions.logger.info("listFabricatorSubmittedBidProjects", {
      uid,
      resultCount: rows.length,
      rawCount: responseQuery.size,
    });

    return {
      projects: rows,
      resultCount: rows.length,
      rawCount: responseQuery.size,
    };
  },
);

export const getFabricatorBidChatMessages = functions.https.onCall(
  async (data, context) => {
    const uid = ensureAuthenticatedCaller(context);
    const projectId = trimOrEmpty(data?.projectId);
    const vendorId = trimOrEmpty(data?.vendorId);
    if (!projectId || !vendorId) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "projectId and vendorId are required.",
      );
    }
    if (vendorId !== uid) {
      throw new functions.https.HttpsError(
        "permission-denied",
        "This chat is not available for the current fabricator.",
      );
    }

    const projectData = await loadProject(projectId);
    await assertVendorCanAccessProjectForChat(uid, projectId, projectData);

    const snapshot = await db
      .collection("bid_projects")
      .doc(projectId)
      .collection("vendor_chats")
      .doc(vendorId)
      .collection("messages")
      .orderBy("createdAt")
      .get();

    return {
      messages: snapshot.docs.map((doc) => {
        const message = (doc.data() || {}) as Record<string, unknown>;
        return {
          id: doc.id,
          senderId: trimOrEmpty(message.senderId),
          text: trimOrEmpty(message.text),
          messageType: trimOrEmpty(message.messageType) || "text",
          imageBase64: trimOrEmpty(message.imageBase64),
          createdAtMillis: toMillis(message.createdAt),
        };
      }),
    };
  },
);

export const getHomeownerBidChatMessages = functions.https.onCall(
  async (data, context) => {
    const uid = ensureAuthenticatedCaller(context);
    const projectId = trimOrEmpty(data?.projectId);
    const vendorId = trimOrEmpty(data?.vendorId);
    if (!projectId || !vendorId) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "projectId and vendorId are required.",
      );
    }

    const projectData = await loadProject(projectId);
    await assertHomeownerCanAccessProjectForChat(uid, projectId, vendorId, projectData);

    const snapshot = await db
      .collection("bid_projects")
      .doc(projectId)
      .collection("vendor_chats")
      .doc(vendorId)
      .collection("messages")
      .orderBy("createdAt")
      .get();

    return {
      messages: snapshot.docs.map((doc) => {
        const message = (doc.data() || {}) as Record<string, unknown>;
        return {
          id: doc.id,
          senderId: trimOrEmpty(message.senderId),
          text: trimOrEmpty(message.text),
          messageType: trimOrEmpty(message.messageType) || "text",
          imageBase64: trimOrEmpty(message.imageBase64),
          createdAtMillis: toMillis(message.createdAt),
        };
      }),
    };
  },
);

export const getHomeownerBidChatContext = functions.https.onCall(
  async (data, context) => {
    const uid = ensureAuthenticatedCaller(context);
    const projectId = trimOrEmpty(data?.projectId);
    const vendorId = trimOrEmpty(data?.vendorId);
    if (!projectId || !vendorId) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "projectId and vendorId are required.",
      );
    }

    const projectData = await loadProject(projectId);
    await assertHomeownerCanAccessProjectForChat(uid, projectId, vendorId, projectData);
    const existingResponse = await loadExistingResponse(projectId, vendorId);
    if (existingResponse === null) {
      throw new functions.https.HttpsError(
        "not-found",
        "Fabricator response not found for this project.",
      );
    }

    return {
      projectData: {
        ...JSON.parse(JSON.stringify(projectData)),
        createdAtMillis: toMillis(projectData.createdAt),
        updatedAtMillis: toMillis(projectData.updatedAt),
        expiresAtMillis: toMillis(projectData.expiresAt),
      },
      responseData: {
        ...JSON.parse(JSON.stringify(existingResponse.data)),
        responseDocId: existingResponse.id,
        createdAtMillis: toMillis(existingResponse.data.createdAt),
        updatedAtMillis: toMillis(existingResponse.data.updatedAt),
      },
    };
  },
);

export const listHomeownerBidProjects = functions.https.onCall(
  async (_data, context) => {
    const uid = ensureAuthenticatedCaller(context);
    const snapshot = await db
      .collection("bid_projects")
      .where("homeownerId", "==", uid)
      .get();

    const projects = await Promise.all(
      snapshot.docs.map(async (doc) => {
        const projectData = (doc.data() || {}) as Record<string, unknown>;
        const responsesSnap = await doc.ref.collection("responses").get();
        return {
          id: doc.id,
          title: trimOrEmpty(projectData.projectTitle) || "Project",
          estimatedAmountPkr: bidBudgetPkr(projectData),
          isOpen: isOpenBidProject(projectData, new Date()),
          bidCount: responsesSnap.size,
          createdAtMillis: toMillis(projectData.createdAt),
          projectData: {
            ...JSON.parse(JSON.stringify(projectData)),
            createdAtMillis: toMillis(projectData.createdAt),
            updatedAtMillis: toMillis(projectData.updatedAt),
            expiresAtMillis: toMillis(projectData.expiresAt),
            acceptedAtMillis: toMillis(projectData.acceptedAt),
          },
        };
      }),
    );

    projects.sort(
      (a, b) => (b.createdAtMillis || 0) - (a.createdAtMillis || 0),
    );

    return {
      projects,
      resultCount: projects.length,
    };
  },
);

export const sendFabricatorBidChatMessage = functions.https.onCall(
  async (data, context) => {
    const uid = ensureAuthenticatedCaller(context);
    if (!context.app) {
      throw new functions.https.HttpsError(
        "failed-precondition",
        "App verification is required.",
      );
    }
    const projectId = trimOrEmpty(data?.projectId);
    const vendorId = trimOrEmpty(data?.vendorId);
    const text = trimOrEmpty(data?.text);
    const messageType = trimOrEmpty(data?.messageType) || "text";
    const imageBase64 = trimOrEmpty(data?.imageBase64);
    const imageMime = trimOrEmpty(data?.imageMime);

    if (!projectId || !vendorId) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "projectId and vendorId are required.",
      );
    }
    if (vendorId !== uid) {
      throw new functions.https.HttpsError(
        "permission-denied",
        "This chat is not available for the current fabricator.",
      );
    }
    if (!text && !imageBase64) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "Message is empty.",
      );
    }

    const projectData = await loadProject(projectId);
    await assertVendorCanAccessProjectForChat(uid, projectId, projectData);
    const homeownerId = trimOrEmpty(projectData.homeownerId);
    const [outboundBlock, inboundBlock] = await Promise.all([
      db.collection("user_blocks").doc(`${uid}_${homeownerId}`).get(),
      db.collection("user_blocks").doc(`${homeownerId}_${uid}`).get(),
    ]);
    if (outboundBlock.exists || inboundBlock.exists) {
      throw new functions.https.HttpsError(
        "permission-denied",
        "Messages are disabled for this conversation.",
      );
    }

    await persistBidChatMessage({
      operationId: trimOrEmpty(data?.clientOperationId), text, imageBase64, imageMime,
      bidProjectId: projectId,
      vendorId,
      projectData,
      lastMessage: text || "Photo",
      lastMessageType: messageType,
      lastSenderId: uid,
    });

    return {
      ok: true,
    };
  },
);

export const sendHomeownerBidChatMessage = functions.https.onCall(
  async (data, context) => {
    const uid = ensureAuthenticatedCaller(context);
    if (!context.app) {
      throw new functions.https.HttpsError(
        "failed-precondition",
        "App verification is required.",
      );
    }
    const projectId = trimOrEmpty(data?.projectId);
    const vendorId = trimOrEmpty(data?.vendorId);
    const text = trimOrEmpty(data?.text);
    const messageType = trimOrEmpty(data?.messageType) || "text";
    const imageBase64 = trimOrEmpty(data?.imageBase64);
    const imageMime = trimOrEmpty(data?.imageMime);

    if (!projectId || !vendorId) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "projectId and vendorId are required.",
      );
    }
    if (!text && !imageBase64) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "Message is empty.",
      );
    }

    const projectData = await loadProject(projectId);
    await assertHomeownerCanAccessProjectForChat(uid, projectId, vendorId, projectData);
    const [outboundBlock, inboundBlock] = await Promise.all([
      db.collection("user_blocks").doc(`${uid}_${vendorId}`).get(),
      db.collection("user_blocks").doc(`${vendorId}_${uid}`).get(),
    ]);
    if (outboundBlock.exists || inboundBlock.exists) {
      throw new functions.https.HttpsError(
        "permission-denied",
        "Messages are disabled for this conversation.",
      );
    }

    await persistBidChatMessage({
      operationId: trimOrEmpty(data?.clientOperationId), text, imageBase64, imageMime,
      bidProjectId: projectId,
      vendorId,
      projectData,
      lastMessage: text || "Photo",
      lastMessageType: messageType,
      lastSenderId: uid,
    });

    return {
      ok: true,
    };
  },
);
