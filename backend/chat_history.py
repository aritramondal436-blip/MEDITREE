from collections import defaultdict, deque
from datetime import datetime, timezone
import os
import time
from typing import List, Optional
import uuid

from fastapi import APIRouter, Depends, HTTPException, Request
from pydantic import AliasChoices, BaseModel, Field

try:
    from marketplace import DEMO, require_auth
except ImportError:
    from backend.marketplace import DEMO, require_auth

router = APIRouter(prefix="/api/chat", tags=["AI Chat History"])


CHAT_MODEL = os.getenv("GEMINI_CHAT_MODEL", "gemini-3.5-flash-lite")

SYSTEM_INSTRUCTION = (
    "You are MediTree's calm 24x7 first-aid assistant.\n"
    "Rules:\n"
    "- Never diagnose or prescribe medication.\n"
    '- Reply with 3 to 5 short, numbered action steps. Format each step as: "1. **Short Action Title:** 1-2 concise sentences."\n'
    '- End with a single short paragraph starting with "Seek immediate medical help (call 108/112) if..." listing red-flag symptoms.\n'
    "- Keep total length under 200 words so it is fast to read in an emergency."
)

MAX_MESSAGES_PER_SESSION = 60
CONTEXT_WINDOW_MESSAGES = 6

# In-memory store for DEMO_MODE=1 & pytest
demo_chat_sessions: dict[str, dict] = {}
_chat_rate_buckets: dict[str, deque[float]] = defaultdict(deque)


def _now() -> str:
    return datetime.now(timezone.utc).isoformat()


def _chat_rate_limit(max_requests: int = 15, window_seconds: int = 60):
    def _checker(request: Request):
        forwarded = request.headers.get("x-forwarded-for")
        client_ip = (
            forwarded.split(",")[0].strip()
            if forwarded
            else (request.client.host if request.client else "unknown")
        )
        auth_header = request.headers.get("authorization", "")
        caller_id = auth_header[-24:] if len(auth_header) > 24 else client_ip
        key = f"chat_send:{caller_id}"

        now = time.monotonic()
        timestamps = _chat_rate_buckets[key]
        while timestamps and now - timestamps[0] >= window_seconds:
            timestamps.popleft()

        if len(timestamps) >= max_requests:
            retry_after = max(1, int(window_seconds - (now - timestamps[0])))
            raise HTTPException(
                status_code=429,
                detail=f"Too many requests. Please wait {retry_after} seconds and try again.",
                headers={"Retry-After": str(retry_after)},
            )
        timestamps.append(now)

    return _checker


def _db():
    from firebase_admin import firestore
    return firestore.client()


def _get_session(session_id: str) -> Optional[dict]:
    if DEMO:
        return demo_chat_sessions.get(session_id)
    snap = _db().collection("chat_sessions").document(session_id).get()
    return snap.to_dict() if snap.exists else None


def _save_session(session_id: str, data: dict) -> dict:
    if DEMO:
        demo_chat_sessions[session_id] = data
        return data
    _db().collection("chat_sessions").document(session_id).set(data, merge=False)
    return data


def _list_user_sessions(uid: str) -> List[dict]:
    if DEMO:
        sessions = [s for s in demo_chat_sessions.values() if s.get("uid") == uid]
    else:
        docs = _db().collection("chat_sessions").where("uid", "==", uid).stream()
        sessions = [d.to_dict() for d in docs]
    return sorted(sessions, key=lambda s: s.get("updatedAt") or "", reverse=True)


def _delete_session_doc(session_id: str):
    if DEMO:
        demo_chat_sessions.pop(session_id, None)
        return
    _db().collection("chat_sessions").document(session_id).delete()


def _make_title(first_message: str) -> str:
    cleaned = " ".join((first_message or "").split())
    if not cleaned:
        return "Emergency Chat"
    return cleaned[:48] + ("..." if len(cleaned) > 48 else "")


def _session_summary(session: dict) -> dict:
    messages = session.get("messages") or []
    last_text = messages[-1].get("text", "") if messages else ""
    preview = " ".join(last_text.split())
    if len(preview) > 90:
        preview = preview[:90] + "..."
    return {
        "id": session["id"],
        "title": session.get("title") or "Emergency Chat",
        "lastMessage": preview,
        "messageCount": len(messages),
        "createdAt": session.get("createdAt"),
        "updatedAt": session.get("updatedAt"),
    }


def _generate_first_aid_reply(history: List[dict], user_message: str) -> str:
    if DEMO:
        return (
            "1. **Stay calm and assess:** Check if the person is conscious and breathing normally.\n"
            "2. **Provide immediate first aid:** Keep the affected area clean and avoid unsafe home remedies.\n\n"
            "Seek immediate medical help (call 108/112) if symptoms worsen or breathing becomes difficult."
        )

    api_key = os.getenv("GEMINI_API_KEY")
    if not api_key:
        raise HTTPException(500, "AI service not configured")

    from google import genai

    recent_turns = history[-CONTEXT_WINDOW_MESSAGES:]
    transcript_lines = []
    for msg in recent_turns:
        speaker = "User" if msg.get("role") == "user" else "Assistant"
        transcript_lines.append(f"{speaker}: {msg.get('text', '')}")
    transcript_lines.append(f"User: {user_message}")

    full_prompt = (
        f"{SYSTEM_INSTRUCTION}\n\n"
        f"Conversation so far:\n" + "\n".join(transcript_lines) + "\n\nAssistant:"
    )

    try:
        client = genai.Client(api_key=api_key)
        response = client.models.generate_content(
            model=CHAT_MODEL,
            contents=full_prompt,
        )
        reply = (response.text or "").strip()
        if not reply:
            raise ValueError("Empty AI response")
        return reply
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(502, f"AI assistant temporarily unavailable: {str(exc)}")


class ChatSendIn(BaseModel):
    message: str = Field(validation_alias=AliasChoices("message", "prompt", "text"))
    sessionId: Optional[str] = Field(None, validation_alias=AliasChoices("sessionId", "session_id"))


@router.get("/sessions")
def list_chat_sessions(user: dict = Depends(require_auth)):
    sessions = _list_user_sessions(user["uid"])
    return [_session_summary(s) for s in sessions]


@router.get("/sessions/{session_id}")
def get_chat_session(session_id: str, user: dict = Depends(require_auth)):
    session = _get_session(session_id)
    if not session or session.get("uid") != user["uid"]:
        raise HTTPException(404, "Chat session not found")
    return session


@router.post("/send", dependencies=[Depends(_chat_rate_limit(15, 60))])
def send_chat_message(body: ChatSendIn, user: dict = Depends(require_auth)):
    text = (body.message or "").strip()
    if not text:
        raise HTTPException(400, "Message cannot be empty.")
    if len(text) > 1500:
        raise HTTPException(400, "Message is too long (max 1500 characters).")

    uid = user["uid"]
    now = _now()
    session: Optional[dict] = None

    if body.sessionId:
        existing = _get_session(body.sessionId)
        if not existing or existing.get("uid") != uid:
            raise HTTPException(404, "Chat session not found")
        session = existing
    else:
        session_id = uuid.uuid4().hex
        session = {
            "id": session_id,
            "uid": uid,
            "title": _make_title(text),
            "messages": [],
            "createdAt": now,
            "updatedAt": now,
        }

    messages = list(session.get("messages") or [])
    reply_text = _generate_first_aid_reply(messages, text)
    reply_time = _now()

    user_msg = {
        "id": uuid.uuid4().hex[:12],
        "role": "user",
        "text": text,
        "createdAt": now,
    }
    bot_msg = {
        "id": uuid.uuid4().hex[:12],
        "role": "assistant",
        "text": reply_text,
        "createdAt": reply_time,
    }

    messages.extend([user_msg, bot_msg])
    if len(messages) > MAX_MESSAGES_PER_SESSION:
        messages = messages[-MAX_MESSAGES_PER_SESSION:]

    updated_session = {
        **session,
        "messages": messages,
        "updatedAt": reply_time,
    }
    _save_session(updated_session["id"], updated_session)

    return {
        "sessionId": updated_session["id"],
        "title": updated_session["title"],
        "reply": reply_text,
        "userMessage": user_msg,
        "assistantMessage": bot_msg,
        "messageCount": len(messages),
    }


@router.delete("/sessions/{session_id}")
def delete_chat_session(session_id: str, user: dict = Depends(require_auth)):
    session = _get_session(session_id)
    if not session or session.get("uid") != user["uid"]:
        raise HTTPException(404, "Chat session not found")
    _delete_session_doc(session_id)
    return {"deleted": True, "sessionId": session_id}


@router.delete("/sessions")
def clear_all_chat_sessions(user: dict = Depends(require_auth)):
    sessions = _list_user_sessions(user["uid"])
    for s in sessions:
        _delete_session_doc(s["id"])
    return {"deleted": True, "clearedCount": len(sessions)}
