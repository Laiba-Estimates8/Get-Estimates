import { useState } from "react";
import { getHomeownerAppPictures, uploadHomeownerAppPicture } from "../firebase/services";
import defaultHomeownerHeroHeader from "../../../../assets/images/home_owner_header_bg.png";
import defaultBanner0 from "../../../../apps/homeowner-app/assets/images/onboarding_page_2_hero.png";
import defaultBanner1 from "../../../../assets/images/young_logo_bg.png";
import defaultBanner2 from "../../../../assets/images/ls_page_1_bg.png";

function GalleryPage() {
  const [selectedApp, setSelectedApp] = useState("");
  const [homeownerPictures, setHomeownerPictures] = useState(null);
  const [uploadingSlot, setUploadingSlot] = useState("");
  const [imageDims, setImageDims] = useState({});
  const [pendingFiles, setPendingFiles] = useState({});
  const [message, setMessage] = useState("");
  const [error, setError] = useState("");

  const homeownerSlots = [
    { key: "homepage_hero_header_image", label: "Homepage Hero Header Image" },
    { key: "homepage_ad_banner", label: "Homepage ad banner" },
    { key: "window_estimate_header_image", label: "Window Estimate Header Image" },
    { key: "aluminum_panel_header_image", label: "Aluminum Panel Header Image" },
  ];

  async function ensureHomeownerPicturesLoaded() {
    if (homeownerPictures) return;
    const data = await getHomeownerAppPictures();
    setHomeownerPictures(data);
  }

  async function onUploadSlot(slotKey, file) {
    if (!file) return;
    setUploadingSlot(slotKey);
    setError("");
    setMessage("");
    try {
      await uploadHomeownerAppPicture({ slotKey, file });
      const next = await getHomeownerAppPictures();
      setHomeownerPictures(next);
      setPendingFiles((prev) => {
        const nextMap = { ...(prev || {}) };
        delete nextMap[slotKey];
        return nextMap;
      });
      setMessage("Image uploaded.");
    } catch (e) {
      setError(e instanceof Error ? e.message : "Upload failed.");
    } finally {
      setUploadingSlot("");
    }
  }

  function setDims(slotKey, w, h) {
    if (!w || !h) return;
    setImageDims((prev) => {
      const nextKey = String(slotKey || "");
      const next = { ...(prev || {}) };
      next[nextKey] = { w, h };
      return next;
    });
  }

  function resolveSlotRecord(slotKey) {
    return (
      homeownerPictures?.[slotKey] ??
      homeownerPictures?.[String(slotKey).replace(/[^a-z0-9]+/gi, "_").toLowerCase()] ??
      null
    );
  }

  function UploadBox({ slotKey, disabled, size }) {
    const pending = pendingFiles?.[slotKey] ?? null;
    return (
      <div
        className="opt-drop"
        style={{
          width: size?.w ?? "100%",
          height: size?.h ?? "auto",
          maxHeight: size?.h ?? 220,
          aspectRatio: "auto",
          cursor: disabled ? "not-allowed" : "pointer",
        }}
      >
        <input
          className="opt-drop-input"
          type="file"
          accept="image/*"
          disabled={disabled}
          onChange={(e) => {
            const file = e.target.files?.[0] ?? null;
            if (file) {
              setPendingFiles((prev) => ({ ...(prev || {}), [slotKey]: file }));
            }
            e.currentTarget.value = "";
          }}
        />
        <div style={{ display: "grid", placeItems: "center", gap: 10, padding: 12 }}>
          <div className="opt-drop-plus">+</div>
          <div className="muted small">
            {disabled ? "Uploading…" : pending ? `Selected: ${pending.name}` : "Choose image"}
          </div>
        </div>
      </div>
    );
  }

  return (
    <>
      <header className="section">
        <h2>App Pictures</h2>
      </header>
      <div className="card app-pictures-app-picker">
        <div className="subcat-grid" style={{ gridTemplateColumns: "repeat(2, minmax(0, 1fr))" }}>
          <button
            type="button"
            className={selectedApp === "homeowner" ? "subcat-btn active" : "subcat-btn"}
            onClick={async () => {
              setSelectedApp("homeowner");
              await ensureHomeownerPicturesLoaded();
            }}
          >
            <span className="subcat-label">Home Owner App</span>
          </button>
          <button type="button" className="subcat-btn" disabled aria-disabled="true">
            <span className="subcat-label">Fabricator App (Disabled for now)</span>
          </button>
        </div>
      </div>

      {selectedApp === "homeowner" ? (
        <div className="card app-pictures-app-picker" style={{ marginTop: 12 }}>
          {message ? <p className="admin-flash-success">{message}</p> : null}
          {error ? <p className="error">{error}</p> : null}

          <div style={{ display: "grid", gap: 12 }}>
            {homeownerSlots.map((slot) => {
              const isHero = slot.key === "homepage_hero_header_image";
              const isBanner = slot.key === "homepage_ad_banner";
              const isWindowHeader = slot.key === "window_estimate_header_image";

              const current = resolveSlotRecord(slot.key);
              const currentUrl = current?.imageUrl ?? "";
              const dims = imageDims?.[slot.key] ?? null;
              const fallbackUrl = isHero ? defaultHomeownerHeroHeader : "";
              const previewUrl = currentUrl || fallbackUrl;
              const pending = pendingFiles?.[slot.key] ?? null;

              if (isBanner) {
                const bannerSlots = [
                  {
                    key: "homepage_ad_banner_0",
                    label: "Banner 1",
                    fallback: defaultBanner0,
                  },
                  {
                    key: "homepage_ad_banner_1",
                    label: "Banner 2",
                    fallback: defaultBanner1,
                  },
                  {
                    key: "homepage_ad_banner_2",
                    label: "Banner 3",
                    fallback: defaultBanner2,
                  },
                ];

                return (
                  <div key={slot.key} className="card" style={{ padding: 14 }}>
                    <h3 style={{ margin: "0 0 10px", fontSize: 14 }}>{slot.label}</h3>

                    <div style={{ display: "grid", gap: 12 }}>
                      {bannerSlots.map((b) => {
                        const rec = resolveSlotRecord(b.key);
                        const url = rec?.imageUrl ?? "";
                        const preview = url || b.fallback;
                        const dims = imageDims?.[b.key] ?? null;
                        const pending = pendingFiles?.[b.key] ?? null;
                        const size = { w: 311, h: 165 };

                        return (
                          <div
                            key={b.key}
                            style={{
                              display: "grid",
                              gridTemplateColumns: `${size.w}px ${size.w}px`,
                              gap: 12,
                              alignItems: "start",
                              justifyContent: "space-between",
                            }}
                          >
                            <div style={{ overflowX: "auto" }}>
                              <div style={{ display: "grid", gap: 8 }}>
                                <h4 style={{ margin: "0 0 2px", fontSize: 13, fontWeight: 700 }}>{b.label}</h4>
                                <img
                                  src={preview}
                                  alt=""
                                  onLoad={(e) => {
                                    const el = e.currentTarget;
                                    setDims(b.key, el.naturalWidth, el.naturalHeight);
                                  }}
                                  style={{
                                    width: size.w,
                                    height: size.h,
                                    objectFit: "cover",
                                    borderRadius: 12,
                                    display: "block",
                                  }}
                                />
                                <div className="muted small">
                                  {dims ? `Image pixels: ${dims.w}×${dims.h}` : "Image pixels: —"}{" "}
                                  <span className="muted small" style={{ marginLeft: 8 }}>
                                    Recommended: 933×495 (~1.89:1)
                                  </span>
                                </div>
                              </div>
                            </div>

                            <div style={{ width: size.w }}>
                              <div style={{ display: "grid", gap: 10, justifyItems: "start" }}>
                                <UploadBox
                                  slotKey={b.key}
                                  disabled={uploadingSlot === b.key}
                                  size={size}
                                />
                                <button
                                  type="button"
                                  className="btn btn-accent"
                                  style={{ width: size.w }}
                                  disabled={!pending || uploadingSlot === b.key}
                                  onClick={() => {
                                    if (pending) onUploadSlot(b.key, pending);
                                  }}
                                >
                                  {uploadingSlot === b.key ? "Updating…" : "Update"}
                                </button>
                              </div>
                            </div>
                          </div>
                        );
                      })}
                    </div>
                  </div>
                );
              }

              if (isWindowHeader) {
                const windowFallback = defaultHomeownerHeroHeader;
                const windowPreview = currentUrl || windowFallback;
                const windowDims = imageDims?.[slot.key] ?? null;
                return (
                  <div key={slot.key} className="card" style={{ padding: 14 }}>
                    <h3 style={{ margin: "0 0 10px", fontSize: 14 }}>{slot.label}</h3>
                    <div
                      style={{
                        display: "grid",
                        gridTemplateColumns: "1fr 311px",
                        gap: 12,
                        alignItems: "start",
                      }}
                    >
                      <div style={{ overflowX: "auto" }}>
                        <div style={{ display: "grid", gap: 8 }}>
                          <img
                            src={windowPreview}
                            alt=""
                            onLoad={(e) => {
                              const el = e.currentTarget;
                              setDims(slot.key, el.naturalWidth, el.naturalHeight);
                            }}
                            style={{
                              width: windowDims?.w ?? 375,
                              height: windowDims?.h ?? 369,
                              objectFit: "contain",
                              borderRadius: 12,
                              display: "block",
                              background: "rgba(255,255,255,0.7)",
                            }}
                          />
                          <div className="muted small">
                            {windowDims ? `Image pixels: ${windowDims.w}×${windowDims.h}` : "Image pixels: —"}{" "}
                            <span className="muted small" style={{ marginLeft: 8 }}>
                              Recommended: 1125×858 (~1.31:1)
                            </span>
                          </div>
                          {!currentUrl ? (
                            <div className="muted small">Showing current Window Estimate default header (not uploaded yet).</div>
                          ) : null}
                        </div>
                      </div>
                      <div style={{ width: 311 }}>
                        <div style={{ display: "grid", gap: 10, justifyItems: "start", width: 311 }}>
                          <UploadBox
                            slotKey={slot.key}
                            disabled={uploadingSlot === slot.key}
                            size={{ w: 311, h: 165 }}
                          />
                          <button
                            type="button"
                            className="btn btn-accent"
                            style={{ width: 311 }}
                            disabled={!pending || uploadingSlot === slot.key}
                            onClick={() => {
                              if (pending) onUploadSlot(slot.key, pending);
                            }}
                          >
                            {uploadingSlot === slot.key ? "Updating…" : "Update"}
                          </button>
                        </div>
                      </div>
                    </div>
                  </div>
                );
              }

              if (slot.key === "aluminum_panel_header_image") {
                const aluminumFallback = defaultHomeownerHeroHeader;
                const aluminumPreview = currentUrl || aluminumFallback;
                const aluminumDims = imageDims?.[slot.key] ?? null;
                return (
                  <div key={slot.key} className="card" style={{ padding: 14 }}>
                    <h3 style={{ margin: "0 0 10px", fontSize: 14 }}>{slot.label}</h3>
                    <div
                      style={{
                        display: "grid",
                        gridTemplateColumns: "1fr 311px",
                        gap: 12,
                        alignItems: "start",
                      }}
                    >
                      <div style={{ overflowX: "auto" }}>
                        <div style={{ display: "grid", gap: 8 }}>
                          <img
                            src={aluminumPreview}
                            alt=""
                            onLoad={(e) => {
                              const el = e.currentTarget;
                              setDims(slot.key, el.naturalWidth, el.naturalHeight);
                            }}
                            style={{
                              width: aluminumDims?.w ?? 375,
                              height: aluminumDims?.h ?? 369,
                              objectFit: "contain",
                              borderRadius: 12,
                              display: "block",
                              background: "rgba(255,255,255,0.7)",
                            }}
                          />
                          <div className="muted small">
                            {aluminumDims ? `Image pixels: ${aluminumDims.w}×${aluminumDims.h}` : "Image pixels: —"}{" "}
                            <span className="muted small" style={{ marginLeft: 8 }}>
                              Recommended: 1125×858 (~1.31:1)
                            </span>
                          </div>
                          {!currentUrl ? (
                            <div className="muted small">Showing current Aluminum Panel default header (not uploaded yet).</div>
                          ) : null}
                        </div>
                      </div>
                      <div style={{ display: "grid", gap: 10, justifyItems: "start", width: 311 }}>
                        <UploadBox
                          slotKey={slot.key}
                          disabled={uploadingSlot === slot.key}
                          size={{ w: 311, h: 165 }}
                        />
                        <button
                          type="button"
                          className="btn btn-accent"
                          style={{ width: 311 }}
                          disabled={!pending || uploadingSlot === slot.key}
                          onClick={() => {
                            if (pending) onUploadSlot(slot.key, pending);
                          }}
                        >
                          {uploadingSlot === slot.key ? "Updating…" : "Update"}
                        </button>
                      </div>
                    </div>
                  </div>
                );
              }

              return (
                <div key={slot.key} className="card" style={{ padding: 14 }}>
                  <h3 style={{ margin: "0 0 10px", fontSize: 14 }}>{slot.label}</h3>
                  {isHero ? (
                    <div style={{ display: "grid", gridTemplateColumns: "auto 1fr", gap: 12, alignItems: "start" }}>
                      <div style={{ overflowX: "auto" }}>
                        {previewUrl ? (
                          <div style={{ display: "grid", gap: 8 }}>
                            <img
                              src={previewUrl}
                              alt=""
                              onLoad={(e) => {
                                const el = e.currentTarget;
                                setDims(slot.key, el.naturalWidth, el.naturalHeight);
                              }}
                              style={{
                                width: 375,
                                height: 369,
                                objectFit: "cover",
                                borderRadius: 12,
                                display: "block",
                              }}
                            />
                            <div className="muted small">
                              {dims ? `Image pixels: ${dims.w}×${dims.h}` : "Image pixels: —"}{" "}
                              <span className="muted small" style={{ marginLeft: 8 }}>
                                Recommended: 1080×820 (or larger, same aspect)
                              </span>
                            </div>
                            {!currentUrl ? (
                              <div className="muted small">Showing current Home Owner app default image (not uploaded yet).</div>
                            ) : null}
                          </div>
                        ) : (
                          <div className="opt-drop" style={{ maxHeight: 220, cursor: "default" }}>
                            <div className="muted small" style={{ padding: 12 }}>
                              No image uploaded yet.
                            </div>
                          </div>
                        )}
                      </div>
                      <div style={{ width: 311 }}>
                        <div style={{ display: "grid", gap: 10, justifyItems: "start", width: 311 }}>
                          <UploadBox
                            slotKey={slot.key}
                            disabled={uploadingSlot === slot.key}
                            size={{ w: 311, h: 165 }}
                          />
                          <button
                            type="button"
                            className="btn btn-accent"
                            style={{ width: 311 }}
                            disabled={!pending || uploadingSlot === slot.key}
                            onClick={() => {
                              if (pending) onUploadSlot(slot.key, pending);
                            }}
                          >
                            {uploadingSlot === slot.key ? "Updating…" : "Update"}
                          </button>
                        </div>
                      </div>
                    </div>
                  ) : (
                    <div
                      style={{
                        display: "grid",
                        gridTemplateColumns: "1fr 311px",
                        gap: 12,
                        alignItems: "start",
                      }}
                    >
                      <div>
                        {currentUrl ? (
                          <div style={{ display: "grid", gap: 10 }}>
                            <img
                              src={currentUrl}
                              alt=""
                              onLoad={(e) => {
                                const el = e.currentTarget;
                                setDims(slot.key, el.naturalWidth, el.naturalHeight);
                              }}
                              style={{ width: "100%", maxHeight: 220, objectFit: "cover", borderRadius: 12 }}
                            />
                            <div className="muted small">
                              {dims ? `Current image size: ${dims.w}×${dims.h}` : "Current image size: —"}
                            </div>
                          </div>
                        ) : (
                          <div className="opt-drop" style={{ maxHeight: 220, cursor: "default" }}>
                            <div className="muted small" style={{ padding: 12 }}>
                              No image uploaded yet.
                            </div>
                          </div>
                        )}
                      </div>

                      <div style={{ display: "grid", gap: 10, justifyItems: "start", width: 311 }}>
                        <UploadBox
                          slotKey={slot.key}
                          disabled={uploadingSlot === slot.key}
                          size={{ w: 311, h: 165 }}
                        />
                        <button
                          type="button"
                          className="btn btn-accent"
                          style={{ width: 311 }}
                          disabled={!pendingFiles?.[slot.key] || uploadingSlot === slot.key}
                          onClick={() => {
                            const pending = pendingFiles?.[slot.key] ?? null;
                            if (pending) onUploadSlot(slot.key, pending);
                          }}
                        >
                          {uploadingSlot === slot.key ? "Updating…" : "Update"}
                        </button>
                      </div>
                    </div>
                  )}
                </div>
              );
            })}
          </div>
        </div>
      ) : null}
    </>
  );
}

export default GalleryPage;
