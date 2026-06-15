import { useEffect, useMemo, useRef, useState } from "react";

const SUPPORT_TOPICS = [
  "furniture collections",
  "inspiration gallery",
  "product availability",
  "product details",
  "blog articles",
  "delivery and installation",
  "estimate and quote process",
  "contact options",
  "privacy policy",
  "terms and conditions",
];

const OUT_OF_SCOPE_MESSAGE =
  "I can only help with Get Estimates website topics like furniture, inspiration gallery items, blogs, estimates, delivery, and contact information.";

const SYSTEM_PROMPT = `
You are the 24/7 support assistant for the Get Estimates furniture website.
Only answer questions that are directly related to the website, including:
${SUPPORT_TOPICS.map((topic) => `- ${topic}`).join("\n")}

Strict rules:
- If a question is outside the website scope, politely refuse and redirect to the supported topics.
- Never invent prices, policies, stock, or delivery times if the site does not provide them.
- Keep answers concise, practical, and friendly.
- If the user asks about an estimate, suggest they use the contact or estimate flow on the site.
- If the user asks for product specifics, answer only from the site's furniture, inspiration, blog, or legal content.
`.trim();

const GREETINGS = [
  "Hi, I can help with the website, furniture categories, inspiration gallery, blogs, and estimate questions.",
  "Hello, ask me about products, inspiration ideas, blog posts, delivery, or how to contact the team.",
];

function isInScope(message) {
  const text = message.toLowerCase();
  const keywords = [
    "estimate",
    "quote",
    "furniture",
    "sofa",
    "bedroom",
    "dining",
    "living room",
    "inspiration",
    "gallery",
    "blog",
    "delivery",
    "installation",
    "contact",
    "privacy",
    "terms",
    "product",
    "catalog",
    "catalogue",
    "room",
    "home office",
    "wardrobe",
    "outdoor",
    "kids",
  ];

  return keywords.some((keyword) => text.includes(keyword));
}

function buildMessages(history, userMessage) {
  const recent = history.slice(-8).map((item) => ({
    role: item.role,
    content: item.content,
  }));

  return [
    { role: "system", content: SYSTEM_PROMPT },
    ...recent,
    { role: "user", content: userMessage },
  ];
}

export function SupportChatWidget() {
  const [open, setOpen] = useState(false);
  const [messages, setMessages] = useState([
    { role: "assistant", content: GREETINGS[0] },
  ]);
  const [input, setInput] = useState("");
  const [loading, setLoading] = useState(false);
  const messagesEndRef = useRef(null);

  const groqApiKey = import.meta.env.VITE_GROQ_API_KEY || "";
  const groqModel = import.meta.env.VITE_GROQ_MODEL || "llama-3.1-8b-instant";

  const canUseApi = useMemo(() => Boolean(groqApiKey), [groqApiKey]);

  useEffect(() => {
    messagesEndRef.current?.scrollIntoView({ behavior: "smooth", block: "end" });
  }, [messages, open]);

  async function sendMessage(event) {
    event.preventDefault();
    const text = input.trim();
    if (!text || loading) {
      return;
    }

    const nextUserMessage = { role: "user", content: text };
    setMessages((current) => [...current, nextUserMessage]);
    setInput("");

    if (!isInScope(text)) {
      setMessages((current) => [
        ...current,
        { role: "assistant", content: OUT_OF_SCOPE_MESSAGE },
      ]);
      return;
    }

    if (!canUseApi) {
      setMessages((current) => [
        ...current,
        {
          role: "assistant",
          content:
            "The chatbot is ready, but the Groq API key is missing. Add `VITE_GROQ_API_KEY` to enable live replies.",
        },
      ]);
      return;
    }

    setLoading(true);
    try {
      const response = await fetch("https://api.groq.com/openai/v1/chat/completions", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${groqApiKey}`,
        },
        body: JSON.stringify({
          model: groqModel,
          messages: buildMessages(messages, text),
          temperature: 0.2,
          max_tokens: 300,
        }),
      });

      if (!response.ok) {
        throw new Error(`Groq request failed with status ${response.status}`);
      }

      const data = await response.json();
      const reply = data?.choices?.[0]?.message?.content?.trim();

      setMessages((current) => [
        ...current,
        {
          role: "assistant",
          content: reply || "I could not generate a response right now. Please try again.",
        },
      ]);
    } catch {
      setMessages((current) => [
        ...current,
        {
          role: "assistant",
          content: "Something went wrong while contacting the assistant. Please try again in a moment.",
        },
      ]);
    } finally {
      setLoading(false);
    }
  }

  return (
    <div className="support-chat">
      {open ? (
        <section className="support-chat__panel" aria-label="Support chat">
          <header className="support-chat__header">
            <div>
              <p className="support-chat__eyebrow">24/7 support</p>
              <h2 className="support-chat__title">Get Estimates Assistant</h2>
            </div>
            <button type="button" className="support-chat__close" onClick={() => setOpen(false)} aria-label="Close chat">
              ×
            </button>
          </header>
          <div className="support-chat__messages">
            {messages.map((message, index) => (
              <div
                key={`${message.role}-${index}`}
                className={`support-chat__message support-chat__message--${message.role}`}
              >
                {message.content}
              </div>
            ))}
            {loading ? <div className="support-chat__message support-chat__message--assistant">Typing…</div> : null}
            <div ref={messagesEndRef} />
          </div>
          <form className="support-chat__form" onSubmit={sendMessage}>
            <input
              type="text"
              value={input}
              onChange={(event) => setInput(event.target.value)}
              placeholder="Ask about products, estimates, or delivery"
              aria-label="Chat message"
            />
            <button type="submit" className="support-chat__send">
              Send
            </button>
          </form>
        </section>
      ) : null}
      <button type="button" className="support-chat__launcher" onClick={() => setOpen(true)}>
        Chat with us
      </button>
    </div>
  );
}
