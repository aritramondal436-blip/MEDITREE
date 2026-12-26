import os, uuid
from datetime import datetime, timezone
from typing import Literal, Optional
from fastapi import FastAPI, Depends, HTTPException, Header
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from google import genai
from google.genai import types

DEMO = os.getenv("DEMO_MODE") == "1"   # no Firebase, data kept in memory
if not DEMO:
    import firebase_admin
    from firebase_admin import auth, firestore
    firebase_admin.initialize_app()    # reads GOOGLE_APPLICATION_CREDENTIALS
    db = firestore.client()
memory = {}

app = FastAPI(title="Meditree API")
# Open CORS is for the hackathon only
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

def user_id(authorization: str = Header("")) -> str:
    if DEMO:
        return "demo-user"
    try:
        return auth.verify_id_token(authorization.removeprefix("Bearer "))["uid"]
    except Exception:
        raise HTTPException(401, "Please log in again")

def save(uid, col, data, doc_id=None):
    doc_id = doc_id or uuid.uuid4().hex
    data = {**data, "id": doc_id}
    if DEMO:
        memory.setdefault((uid, col), {})[doc_id] = data
    else:
        db.collection("users").document(uid).collection(col).document(doc_id).set(data)
    return data

def all_docs(uid, col):
    if DEMO:
        return list(memory.get((uid, col), {}).values())
    return [d.to_dict() for d in db.collection("users").document(uid).collection(col).stream()]

def one(uid, col, doc_id):
    for d in all_docs(uid, col):
        if d["id"] == doc_id:
            return d
    raise HTTPException(404, "Not found")

def now():
    return datetime.now(timezone.utc).isoformat()

class Profile(BaseModel):
    name: str
    email: str
    phone: str
    address: str = ""
    bloodGroup: str = ""
    height: str = ""
    weight: str = ""
    allergies: str = ""

class Appointment(BaseModel):
    service: Literal["ambulance", "doctors", "hospitals", "pharmacy", "nurses", "tests"]
    title: str
    subtitle: str = ""
    date: str
    time: str
    location: str
    price: str

class Ambulance(BaseModel):
    pickupAddress: str
    destinationAddress: str
    patientName: str
    phone: str
    notes: str = ""
    latitude: Optional[float] = None
    longitude: Optional[float] = None

class Order(BaseModel):
    medicineName: str
    price: str
    quantity: int = Field(gt=0)
    customerName: str
    phone: str
    address: str
    prescriptionName: Optional[str] = None
    requiresPrescription: bool = False
    notes: str = ""

@app.get("/profile")
def get_profile(uid=Depends(user_id)):
    return one(uid, "profile", "me")

@app.put("/profile")
def put_profile(p: Profile, uid=Depends(user_id)):
    return save(uid, "profile", p.model_dump(), "me")

def resource(path, model, first_status):
    def create(item: model, uid=Depends(user_id)):
        doc = save(uid, path, {**item.model_dump(), "status": first_status, "createdAt": now()})
        save(uid, "notifications", {"title": "Request received", "read": False,
             "message": f"Your {path} request was received.", "createdAt": now()})
        return doc
    def listing(uid=Depends(user_id)):
        return sorted(all_docs(uid, path), key=lambda d: d["createdAt"], reverse=True)
    def cancel(doc_id: str, uid=Depends(user_id)):
        doc = one(uid, path, doc_id)
        return save(uid, path, {**doc, "status": "cancelled"}, doc_id)
    app.post(f"/{path}", status_code=201)(create)
    app.get(f"/{path}")(listing)
    app.patch(f"/{path}/{{doc_id}}/cancel")(cancel)

resource("appointments", Appointment, "upcoming")
resource("ambulance-requests", Ambulance, "requested")
resource("medicine-orders", Order, "placed")

@app.get("/reports")
def reports(uid=Depends(user_id)):
    return all_docs(uid, "reports")

@app.get("/notifications")
def notifications(uid=Depends(user_id)):
    return sorted(all_docs(uid, "notifications"), key=lambda d: d["createdAt"], reverse=True)

@app.patch("/notifications/{doc_id}/read")
def mark_read(doc_id: str, uid=Depends(user_id)):
    return save(uid, "notifications", {**one(uid, "notifications", doc_id), "read": True}, doc_id)

class ChatRequest(BaseModel):
    message: str

@app.post("/chat")
def emergency_chat(req: ChatRequest, uid=Depends(user_id)):
    api_key = os.getenv("GEMINI_API_KEY")
    if not api_key:
        raise HTTPException(500, "AI service not configured")
    client = genai.Client(api_key=api_key)
    try:
        response = client.models.generate_content(
            model="gemini-2.5-flash",
            contents=req.message,
            config=types.GenerateContentConfig(
                system_instruction=(
                    "You are MEDI-TREE's 24x7 emergency first-aid assistant. "
                    "Give calm, concise, step-by-step first-aid guidance in plain language. "
                    "If symptoms sound life-threatening (chest pain, heavy bleeding, "
                    "trouble breathing, stroke signs, unconsciousness), immediately tell "
                    "the user to call 108/112 or book an ambulance. Never prescribe "
                    "medication or claim to diagnose conditions."
                ),
            ),
        )
        return {"reply": response.text}
    except Exception as e:
        raise HTTPException(500, f"AI error: {str(e)}")
