import { useEffect, useRef, useState } from "react";
import { sendChatMessage } from "../../lib/groqClient";
import "../../styles/chatbot.css";

const INITIAL_MESSAGES = [
  {
    role: "assistant",
    content:
      "Assalam-o-Alaikum, welcome to Get Estimates.\n\nI can guide you with design ideas, measurements, materials, and estimate requirements. Share a photo, document, or voice note when it helps.\n\nFor real prices and architecture or interior designing, our Support Team will review your details.",
  },
];

const SUGGESTIONS = ["Design guidance", "Interior designing", "House maps", "Talk to Support Team"];
const MAX_FILE_SIZE = 8 * 1024 * 1024;

function fileKind(file) {
  if (file.type.startsWith("image/")) return "image";
  if (file.type.startsWith("audio/")) return "audio";
  return "document";
}

function formatFileSize(bytes) {
  if (bytes < 1024 * 1024) return `${Math.max(1, Math.round(bytes / 1024))} KB`;
  return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
}

function DesignReferenceCard({ design }) {
  if (!design) return null;

  return (
    <a className="gechat__design-card" href={design.link} target="_self">
      {design.imageUrl ? <img className="gechat__design-img" src={design.imageUrl} alt={design.title} /> : null}
      <span className="gechat__design-info">
        <span className="gechat__design-cat">{design.categoryLabel}</span>
        <span className="gechat__design-title">{design.title}</span>
        <span className="gechat__design-link">Open Inspiration Gallery</span>
      </span>
    </a>
  );
}

function AttachmentCard({ attachment, compact = false }) {
  const kind = attachment.kind || fileKind(attachment);
  if (kind === "audio" && attachment.url) {
    return (
      <div className="gechat__attachment gechat__attachment--audio">
        <span className="gechat__attachment-icon" aria-hidden="true">||</span>
        <div className="gechat__attachment-meta">
          <strong>{attachment.name || "Voice note"}</strong>
          <small>Voice note</small>
        </div>
        <audio controls src={attachment.url} />
      </div>
    );
  }

  return (
    <div className={`gechat__attachment${compact ? " gechat__attachment--compact" : ""}`}>
      {kind === "image" && attachment.previewUrl ? (
        <img className="gechat__attachment-preview" src={attachment.previewUrl} alt={attachment.name} />
      ) : (
        <span className="gechat__attachment-icon" aria-hidden="true">{kind === "image" ? "IMG" : "DOC"}</span>
      )}
      <div className="gechat__attachment-meta">
        <strong>{attachment.name}</strong>
        <small>{attachment.size ? formatFileSize(attachment.size) : "Attached file"}</small>
      </div>
    </div>
  );
}

export function ChatWidget() {
  const [open, setOpen] = useState(false);
  const [messages, setMessages] = useState(INITIAL_MESSAGES);
  const [input, setInput] = useState("");
  const [attachments, setAttachments] = useState([]);
  const [sending, setSending] = useState(false);
  const [recording, setRecording] = useState(false);
  const [error, setError] = useState("");
  const bodyRef = useRef(null);
  const fileInputRef = useRef(null);
  const recorderRef = useRef(null);
  const recorderChunksRef = useRef([]);
  const recorderStreamRef = useRef(null);
  const recordingRequestedRef = useRef(false);

  useEffect(() => {
    const openChat = () => setOpen(true);
    const closeOnEscape = (event) => {
      if (event.key === "Escape") setOpen(false);
    };
    window.addEventListener("gechat:open", openChat);
    window.addEventListener("keydown", closeOnEscape);
    return () => {
      window.removeEventListener("gechat:open", openChat);
      window.removeEventListener("keydown", closeOnEscape);
      recorderStreamRef.current?.getTracks().forEach((track) => track.stop());
    };
  }, []);

  useEffect(() => {
    if (bodyRef.current) bodyRef.current.scrollTop = bodyRef.current.scrollHeight;
  }, [messages, sending, open]);

  function handleFiles(event) {
    const selected = Array.from(event.target.files || []);
    event.target.value = "";
    const accepted = selected.filter((file) => file.size <= MAX_FILE_SIZE);
    if (accepted.length !== selected.length) {
      setError("Files must be 8 MB or smaller.");
    }
    const next = accepted.slice(0, 3 - attachments.length).map((file) => {
      const attachment = { id: `${file.name}-${file.lastModified}`, name: file.name, size: file.size, type: file.type, kind: fileKind(file), file };
      if (file.type.startsWith("image/")) attachment.previewUrl = URL.createObjectURL(file);
      return attachment;
    });
    setAttachments((current) => [...current, ...next]);
  }

  function removeAttachment(id) {
    setAttachments((current) => current.filter((item) => item.id !== id));
  }

  async function startRecording() {
    if (recording || sending || !navigator.mediaDevices?.getUserMedia) return;
    recordingRequestedRef.current = true;
    try {
      const stream = await navigator.mediaDevices.getUserMedia({ audio: true });
      if (!recordingRequestedRef.current) {
        stream.getTracks().forEach((track) => track.stop());
        return;
      }
      const recorder = new MediaRecorder(stream);
      recorderChunksRef.current = [];
      recorderStreamRef.current = stream;
      recorderRef.current = recorder;
      recorder.ondataavailable = (event) => {
        if (event.data.size) recorderChunksRef.current.push(event.data);
      };
      recorder.onstop = () => {
        const blob = new Blob(recorderChunksRef.current, { type: recorder.mimeType || "audio/webm" });
        stream.getTracks().forEach((track) => track.stop());
        recorderStreamRef.current = null;
        recorderRef.current = null;
        if (blob.size) {
          setAttachments((current) => [
            ...current,
            { id: `voice-${Date.now()}`, name: "Voice note", size: blob.size, type: blob.type, kind: "audio", url: URL.createObjectURL(blob) },
          ].slice(-3));
        }
      };
      recorder.start();
      setRecording(true);
    } catch {
      recordingRequestedRef.current = false;
      setError("Microphone access is needed to record a voice note.");
    }
  }

  function stopRecording() {
    recordingRequestedRef.current = false;
    setRecording(false);
    if (recorderRef.current?.state === "recording") recorderRef.current.stop();
  }

  async function submitMessage(nextInput = input, nextAttachments = attachments) {
    const text = nextInput.trim();
    if ((!text && !nextAttachments.length) || sending) return;
    const attachmentSummary = nextAttachments.map((item) => `${item.kind}: ${item.name}`).join(", ");
    const apiText = text || "I have attached a voice note or file for review.";
    const userMessage = { role: "user", content: text || "Attachment shared", attachments: nextAttachments };
    const historyForApi = [...messages, userMessage];
    setMessages(historyForApi);
    setInput("");
    setAttachments([]);
    setSending(true);
    setError("");
    try {
      const reply = await sendChatMessage(historyForApi, apiText, {
        extraContext: attachmentSummary ? `The customer attached ${attachmentSummary}. Ask them to share details with Support Team when a file review is needed.` : "",
      });
      setMessages((current) => [...current, {
        role: "assistant",
        content: reply?.content || "Please talk to our Support Team so they can review your details properly.",
        design: reply?.design || null,
      }]);
    } catch {
      setError("Chat is not available right now. Please try again or contact Support Team.");
      setMessages((current) => [...current, { role: "assistant", content: "Please talk to our Support Team so they can review your request." }]);
    } finally {
      setSending(false);
    }
  }

  return (
    <div className="gechat">
      <button type="button" className={`gechat__launcher${open ? " gechat__launcher--open" : ""}`} onClick={() => setOpen((current) => !current)} aria-label={open ? "Close Get Estimates chat" : "Ask Get Estimates AI Assistant"} aria-expanded={open} aria-controls="get-estimates-chatbot">
        <span className="gechat__launcher-orbit" aria-hidden="true" />
        <span className="gechat__launcher-symbol" aria-hidden="true">AI</span>
        {!open && <span className="gechat__launcher-caption">Ask AI / Support</span>}
      </button>

      {open ? (
        <section className="gechat__panel" id="get-estimates-chatbot" role="dialog" aria-label="Get Estimates AI Assistant">
          <header className="gechat__header">
            <div className="gechat__header-avatar" aria-hidden="true"><span>AI</span></div>
            <div className="gechat__header-info">
              <span className="gechat__eyebrow">GET ESTIMATES / SUPPORT DESK</span>
              <h2 className="gechat__header-title">Design Concierge</h2>
              <p className="gechat__header-status"><span className="gechat__status-dot" /> AI guidance, human-confirmed prices</p>
            </div>
            <button type="button" className="gechat__header-close" onClick={() => setOpen(false)} aria-label="Close chat">x</button>
          </header>

          <div className="gechat__body" ref={bodyRef}>
            <div className="gechat__body-intro"><span className="gechat__intro-line" /> <span>Tell us what you are building</span></div>
            {messages.map((message, index) => (
              <div className={`gechat__row gechat__row--${message.role === "user" ? "user" : "bot"}`} key={`${message.role}-${index}`}>
                {message.role === "assistant" ? <span className="gechat__msg-label">GET ESTIMATES AI</span> : null}
                <div className={`gechat__msg gechat__msg--${message.role === "user" ? "user" : "bot"}`}>{message.content}</div>
                {message.attachments?.length ? <div className="gechat__message-attachments">{message.attachments.map((item) => <AttachmentCard key={item.id} attachment={item} />)}</div> : null}
                <DesignReferenceCard design={message.design} />
              </div>
            ))}
            {sending ? <div className="gechat__msg gechat__msg--bot gechat__msg--typing"><span className="gechat__dot" /><span className="gechat__dot" /><span className="gechat__dot" /></div> : null}
            {messages.length === INITIAL_MESSAGES.length && !sending ? <div className="gechat__suggestions" aria-label="Suggested questions">{SUGGESTIONS.map((suggestion) => <button className="gechat__chip" type="button" key={suggestion} onClick={() => submitMessage(suggestion)}>{suggestion}</button>)}</div> : null}
          </div>

          {error ? <p className="gechat__error">{error}</p> : null}
          {attachments.length ? <div className="gechat__pending-files">{attachments.map((item) => <div className="gechat__pending-file" key={item.id}><AttachmentCard attachment={item} compact /><button type="button" onClick={() => removeAttachment(item.id)} aria-label={`Remove ${item.name}`}>x</button></div>)}</div> : null}

          <form className="gechat__inputbar" onSubmit={(event) => { event.preventDefault(); submitMessage(); }}>
            <input ref={fileInputRef} className="gechat__file-input" type="file" multiple accept="image/*,.pdf,.doc,.docx,.xls,.xlsx,.txt" onChange={handleFiles} />
            <button className="gechat__tool" type="button" onClick={() => fileInputRef.current?.click()} aria-label="Attach a picture or document" disabled={sending}><span aria-hidden="true">+</span></button>
            <input className="gechat__text-input" value={input} onChange={(event) => setInput(event.target.value)} placeholder={recording ? "Recording voice note..." : "Ask about your project..."} aria-label="Message" disabled={sending || recording} />
            <button className={`gechat__mic${recording ? " gechat__mic--recording" : ""}`} type="button" onPointerDown={startRecording} onPointerUp={stopRecording} onPointerCancel={stopRecording} onPointerLeave={recording ? stopRecording : undefined} aria-label="Press and hold to record a voice note" disabled={sending}><span aria-hidden="true">mic</span></button>
            <button className="gechat__send" type="submit" disabled={sending || (!input.trim() && !attachments.length)} aria-label="Send message"><span aria-hidden="true">-&gt;</span></button>
          </form>
          <p className="gechat__footnote">Press and hold mic to record. Attach a photo or document for Support Team review.</p>
        </section>
      ) : null}
    </div>
  );
}
