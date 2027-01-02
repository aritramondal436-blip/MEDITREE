import os, uuid, random
from datetime import datetime, timezone
from typing import Literal, Optional, Union
from fastapi import FastAPI, Depends, HTTPException, Header
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from google import genai
import json
from fastapi import UploadFile, File, Form
from google.genai import types

from collections import defaultdict, deque
import time
from fastapi import Depends, HTTPException, Request

# In-memory sliding-window rate limiter (zero extra pip packages)
_rate_buckets: dict[str, deque[float]] = defaultdict(deque)


def rate_limit(max_requests: int, window_seconds: int = 60, bucket_name: str = "default"):
    def _checker(request: Request):
        forwarded = request.headers.get("x-forwarded-for")
        client_ip = (
            forwarded.split(",")[0].strip()
            if forwarded
            else (request.client.host if request.client else "unknown")
        )
        # Key by Bearer token suffix when logged in so people on shared Wi-Fi
        # don't trigger each other's rate limits
        auth_header = request.headers.get("authorization", "")
        caller_id = auth_header[-24:] if len(auth_header) > 24 else client_ip
        key = f"{bucket_name}:{caller_id}"

        now = time.monotonic()
        timestamps = _rate_buckets[key]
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
    service: str = "tests"
    title: str
    subtitle: str = ""
    date: str
    time: str
    location: str = ""
    laboratory: str = ""
    visitType: str = ""
    price: Union[str, int, float] = ""

    def model_post_init(self, __context):
        if not self.location and self.laboratory:
            self.location = self.laboratory
        self.price = str(self.price)
        
class Ambulance(BaseModel):
    pickupAddress: str
    destinationAddress: str
    patientName: str
    phone: str
    notes: str = ""
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    
class AmbulanceStatusUpdate(BaseModel):
    status: Literal["requested", "accepted", "on_the_way", "arrived", "completed", "cancelled"]
    etaMinutes: Optional[int] = None

DRIVERS_POOL = [
    {
        "name": "Rohit Das",
        "initials": "RD",
        "phone": "+919830011223",
        "vehicleNumber": "WB 20H 7623",
        "vehicleType": "Tata Winger • ALS",
        "rating": 4.8,
    },
    {
        "name": "Suman Ghosh",
        "initials": "SG",
        "phone": "+919830044556",
        "vehicleNumber": "WB 04J 4190",
        "vehicleType": "Force Traveller • ALS",
        "rating": 4.7,
    },
    {
        "name": "Arindam Sen",
        "initials": "AS",
        "phone": "+919830077889",
        "vehicleNumber": "WB 06K 8821",
        "vehicleType": "Tata Winger • BLS",
        "rating": 4.9,
    },
]

STATUS_MESSAGES = {
    "requested": "Looking for a nearby ambulance...",
    "accepted": "Driver has accepted your request and is preparing to leave.",
    "on_the_way": "Ambulance is on the way to your location.",
    "arrived": "Driver has reached your location. Please be ready.",
    "completed": "Trip completed.",
    "cancelled": "Ambulance request was cancelled.",
}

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

@app.post("/ambulance-requests", status_code=201)
def create_ambulance_request(item: Ambulance, uid=Depends(user_id)):
    driver = random.choice(DRIVERS_POOL)
    pickup_lat = item.latitude if item.latitude is not None else 22.5726
    pickup_lng = item.longitude if item.longitude is not None else 88.3639
    timestamp = now()

    doc = save(uid, "ambulance-requests", {
        **item.model_dump(),
        "latitude": pickup_lat,
        "longitude": pickup_lng,
        "status": "accepted",
        "etaMinutes": 8,
        "statusMessage": STATUS_MESSAGES["accepted"],
        "driver": driver,
        "driverLat": round(pickup_lat + 0.012, 6),
        "driverLng": round(pickup_lng + 0.012, 6),
        "createdAt": timestamp,
        "updatedAt": timestamp,
    })
    save(uid, "notifications", {
        "title": "Ambulance assigned",
        "read": False,
        "message": f"{driver['name']} ({driver['vehicleNumber']}) is assigned. ETA ~8 min.",
        "createdAt": timestamp,
    })
    return doc


@app.get("/ambulance-requests")
def list_ambulance_requests(uid=Depends(user_id)):
    return sorted(all_docs(uid, "ambulance-requests"), key=lambda d: d["createdAt"], reverse=True)


@app.get("/ambulance-requests/{doc_id}")
def get_ambulance_request(doc_id: str, uid=Depends(user_id)):
    return one(uid, "ambulance-requests", doc_id)


@app.patch("/ambulance-requests/{doc_id}/status")
def update_ambulance_status(doc_id: str, body: AmbulanceStatusUpdate, uid=Depends(user_id)):
    doc = one(uid, "ambulance-requests", doc_id)
    pickup_lat = doc.get("latitude") if doc.get("latitude") is not None else 22.5726
    pickup_lng = doc.get("longitude") if doc.get("longitude") is not None else 88.3639

    default_eta = {"requested": 10, "accepted": 8, "on_the_way": 4}.get(body.status, 0)
    eta = body.etaMinutes if body.etaMinutes is not None else default_eta

    if body.status == "accepted":
        driver_lat, driver_lng = round(pickup_lat + 0.012, 6), round(pickup_lng + 0.012, 6)
    elif body.status == "on_the_way":
        driver_lat, driver_lng = round(pickup_lat + 0.005, 6), round(pickup_lng + 0.005, 6)
    elif body.status in ("arrived", "completed"):
        driver_lat, driver_lng = round(pickup_lat, 6), round(pickup_lng, 6)
    else:
        driver_lat, driver_lng = doc.get("driverLat"), doc.get("driverLng")

    timestamp = now()
    updated = save(uid, "ambulance-requests", {
        **doc,
        "status": body.status,
        "etaMinutes": eta,
        "statusMessage": STATUS_MESSAGES[body.status],
        "driverLat": driver_lat,
        "driverLng": driver_lng,
        "updatedAt": timestamp,
    }, doc_id)

    if body.status in ("arrived", "cancelled"):
        save(uid, "notifications", {
            "title": "Ambulance arrived" if body.status == "arrived" else "Request cancelled",
            "read": False,
            "message": STATUS_MESSAGES[body.status],
            "createdAt": timestamp,
        })
    return updated


@app.patch("/ambulance-requests/{doc_id}/cancel")
def cancel_ambulance_request(doc_id: str, uid=Depends(user_id)):
    return update_ambulance_status(doc_id, AmbulanceStatusUpdate(status="cancelled"), uid)
    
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

@app.post("/chat", dependencies=[Depends(rate_limit(15, 60, "chat"))])
def emergency_chat(req: ChatRequest, uid=Depends(user_id)):
    api_key = os.getenv("GEMINI_API_KEY")
    if not api_key:
        raise HTTPException(500, "AI service not configured")
    client = genai.Client(api_key=api_key)
    try:
        response = client.models.generate_content(
            model="gemini-3.5-flash-lite",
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

@app.post("/analyze-prescription", dependencies=[Depends(rate_limit(5, 60, "rx"))])
async def analyze_prescription(
    file: UploadFile = File(...),
    medicine_name: str = Form(""),
    user=Depends(user_id),  
):
    if not file.content_type or not file.content_type.startswith("image/"):
        raise HTTPException(status_code=400, detail="Please upload a valid image file (JPG/PNG).")

    image_bytes = await file.read()

    prompt = f"""
    You are a pharmacy prescription verification assistant.
    Analyze this uploaded image carefully.
    The user is trying to order: "{medicine_name or 'Not specified'}".

    Respond ONLY in valid JSON with these exact keys:
    {{
      "is_valid_prescription": true or false,
      "medicine_matched": true or false,
      "medicines_found": ["list of medicine names readable on the prescription"],
      "doctor_or_clinic": "name if visible, else Unknown",
      "summary": "1-2 short sentences explaining what was found or why it is invalid"
    }}
    """
    api_key = os.getenv("GEMINI_API_KEY")
    if not api_key:
        raise HTTPException(500, "AI service not configured")
    client = genai.Client(api_key=api_key)
    try:
        response = client.models.generate_content(
            model="gemini-3.5-flash-lite",
            contents=[
                types.Part.from_bytes(data=image_bytes, mime_type=file.content_type),
                prompt,
            ],
            config=types.GenerateContentConfig(
                response_mime_type="application/json",
            ),
        )
        return json.loads(response.text)
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to analyze prescription: {str(e)}")

try:
    from marketplace import router as marketplace_router
except ImportError:
    from backend.marketplace import router as marketplace_router

app.include_router(marketplace_router)

try:
    from chat_history import router as chat_history_router
except ImportError:
    from backend.chat_history import router as chat_history_router

app.include_router(chat_history_router)

@app.get("/health")
def health_check():
    return {"status": "ok"}
