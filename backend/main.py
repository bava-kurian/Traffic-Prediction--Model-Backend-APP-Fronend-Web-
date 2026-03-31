from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from typing import List, Optional, Dict
import random
import datetime
import os
import joblib
import numpy as np
import json

app = FastAPI(title="Traffic Monitoring API")

# Add CORS middleware to allow requests from Flutter app
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # For development, allow all. In production, be specific.
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.middleware("http")
async def log_requests(request: Request, call_next):
    print(f"Incoming Request: {request.method} {request.url}")
    response = await call_next(request)
    print(f"Response Status: {response.status_code}")
    return response

# --- Global State & Logging ---

# --- Global State & Logging ---

LOG_DIR = "logs"
LOG_FILE = os.path.join(LOG_DIR, "prediction_history.json")

if not os.path.exists(LOG_DIR):
    os.makedirs(LOG_DIR)

# Initialize log file if not exists
if not os.path.exists(LOG_FILE):
    with open(LOG_FILE, "w") as f:
        json.dump([], f)

class TrafficState:
    def __init__(self):
        # 4 Directions as in dashboard.py
        self.directions = ["North", "East", "South", "West"]
        self.vehicle_counts = {d: 25 for d in self.directions} # Initial values
        self.green_times = {d: 30 for d in self.directions}
        self.emergency = False
        self.manual_alerts = []
        
        # Cycle Management
        self.current_phase_idx = 0
        self.cycle_start_time = datetime.datetime.now()
        self.yellow_duration = 3

    def calculate_green_time(self, vehicles, emergency=False):
        if emergency:
            return 90
        return min(90, max(10, vehicles * 2))

    def update_from_prediction(self, north_vehicles, emergency):
        self.emergency = emergency
        
        # We treat the predicted value as 'North' (primary) and randomize others relative to it
        self.vehicle_counts["North"] = north_vehicles
        self.vehicle_counts["East"] = max(10, north_vehicles + random.randint(-10, 20))
        self.vehicle_counts["South"] = max(10, north_vehicles + random.randint(-15, 15))
        self.vehicle_counts["West"] = max(10, north_vehicles + random.randint(-5, 25))

        # Recalculate Green Times
        for d in self.directions:
            self.green_times[d] = self.calculate_green_time(self.vehicle_counts[d], self.emergency)

        # Reset Cycle
        self.current_phase_idx = 0
        self.cycle_start_time = datetime.datetime.now()

global_state = TrafficState()

def append_to_log(entry: Dict):
    try:
        with open(LOG_FILE, "r") as f:
            logs = json.load(f)
    except:
        logs = []
    
    logs.append(entry)
    # Keep only last 50 logs
    if len(logs) > 50:
        logs = logs[-50:]
        
    with open(LOG_FILE, "w") as f:
        json.dump(logs, f, indent=4)

# --- Data Models ---

class TrafficData(BaseModel):
    timestamp: str
    location: str
    vehicle_count: int
    avg_speed: float
    congestion_level: str  # Low, Medium, High

class SignalTiming(BaseModel):
    intersection_id: str
    current_state: str  # Red, Green, Yellow
    duration_remaining: int # seconds
    next_switch: str

class TrafficAlert(BaseModel):
    id: str
    type: str  # Accident, Congestion, Roadwork
    message: str
    severity: str # Low, Medium, Critical
    timestamp: str
    latitude: float
    longitude: float

class PredictRequest(BaseModel):
    Hour: int = Field(..., ge=0, le=23)
    Day: int = Field(..., ge=1, le=31)
    DayOfWeek: int = Field(..., ge=0, le=6)
    Month: int = Field(..., ge=1, le=12)
    Vehicles: int = Field(..., ge=0)
    emergency_vehicle: bool = False

class PredictionResponse(BaseModel):
    predicted_vehicle_count: int
    signal_duration: int
    emergency_override: bool

class SignalOverrideRequest(BaseModel):
    direction: str
    duration: int

class AlertRequest(BaseModel):
    direction: str
    type: str
    message: str
    severity: str
    duration_minutes: int

# --- Model Loading (with Fallback) ---
# Path to existing model in sibling directory
MODEL_PATH = os.path.join("..", "Phase1Project", "train_xgb", "xgb_traffic_predictor.pkl")
model = None

try:
    if os.path.exists(MODEL_PATH):
        model = joblib.load(MODEL_PATH)
        print(f"Loaded model from {MODEL_PATH}")
    else:
        print(f"Model not found at {MODEL_PATH}, using mock prediction.")
except Exception as e:
    print(f"Failed to load model: {e}. Using mock prediction.")

MAX_SIGNAL_DURATION = 90

# --- Endpoints ---

@app.get("/")
def read_root():
    return {"message": "Traffic Monitoring API is running"}

@app.get("/traffic/current", response_model=List[TrafficData])
def get_current_traffic():
    data = []
    for d in global_state.directions:
        count = global_state.vehicle_counts[d]
        
        # Calculate derived metrics
        speed = max(5, 60 - (count * 0.3))
        if count > 80: level = "High"
        elif count > 40: level = "Medium"
        else: level = "Low"

        data.append(TrafficData(
            timestamp=datetime.datetime.now().isoformat(),
            location=f"{d} Approach",
            vehicle_count=count,
            avg_speed=round(speed, 1),
            congestion_level=level
        ))
    return data

@app.get("/signals", response_model=List[SignalTiming])
def get_signals():
    # Update Cycle Logic based on Elapsed Time
    now = datetime.datetime.now()
    elapsed = (now - global_state.cycle_start_time).total_seconds()
    
    current_phase_name = global_state.directions[global_state.current_phase_idx]
    green_duration = global_state.green_times[current_phase_name]
    yellow_duration = global_state.yellow_duration

    # Check phase transitions
    if elapsed > (green_duration + yellow_duration):
        # Move to next phase
        global_state.current_phase_idx = (global_state.current_phase_idx + 1) % 4
        global_state.cycle_start_time = now
        elapsed = 0
        current_phase_name = global_state.directions[global_state.current_phase_idx]
        green_duration = global_state.green_times[current_phase_name]

    # Generate Output
    signals = []
    
    # Calculate time remaining in current phase
    if elapsed < green_duration:
        time_left_in_current = (green_duration + yellow_duration) - elapsed
        current_state_desc = "Green"
        current_color_remaining = int(green_duration - elapsed)
    else:
        time_left_in_current = (green_duration + yellow_duration) - elapsed
        current_state_desc = "Yellow"
        current_color_remaining = int((green_duration + yellow_duration) - elapsed)

    for i in range(4):
        d = global_state.directions[i]
        
        if i == global_state.current_phase_idx:
            # This is the active phase
            signals.append(SignalTiming(
                intersection_id=f"{d} Approach",
                current_state=current_state_desc,
                duration_remaining=max(0, current_color_remaining),
                next_switch=""
            ))
        else:
            # This phase is Red. Calculate time until it becomes Green.
            # Wait time = (Time left in current) + (Time of all phases between current and this one)
            wait_time = time_left_in_current
            
            # Start checking from the next phase after current
            check_idx = (global_state.current_phase_idx + 1) % 4
            
            while check_idx != i:
                p_name = global_state.directions[check_idx]
                p_duration = global_state.green_times[p_name] + global_state.yellow_duration
                wait_time += p_duration
                check_idx = (check_idx + 1) % 4
            
            signals.append(SignalTiming(
                intersection_id=f"{d} Approach",
                current_state="Red",
                duration_remaining=int(max(0, wait_time)),
                next_switch=""
            ))
    return signals

@app.post("/signals/override")
def override_signal(req: SignalOverrideRequest):
    if req.direction in global_state.directions:
        global_state.green_times[req.direction] = req.duration
        return {"status": "success", "message": f"Updated {req.direction} duration to {req.duration}s"}
    else:
        raise HTTPException(status_code=400, detail="Invalid direction")

@app.get("/alerts", response_model=List[TrafficAlert])
def get_alerts():
    alerts = []
    # Generate alerts based on critical counts in any direction
    for d in global_state.directions:
        count = global_state.vehicle_counts[d]
        if count > 80:
             alerts.append(TrafficAlert(
                id=str(random.randint(1000, 9999)),
                type="Congestion",
                message=f"Heavy traffic at {d} Approach ({count} vehicles).",
                severity="High",
                timestamp=datetime.datetime.now().isoformat(),
                latitude=0.0,
                longitude=0.0
            ))
            
    if global_state.emergency:
         alerts.append(TrafficAlert(
            id=str(random.randint(1000, 9999)),
            type="Emergency",
            message="Emergency vehicle active. Priority signals enabled.",
            severity="Critical",
            timestamp=datetime.datetime.now().isoformat(),
            latitude=0.0,
            longitude=0.0
        ))

    # Prune expired manual alerts and append active ones
    now = datetime.datetime.now()
    valid_manual_alerts = []
    for alert, expires_at in global_state.manual_alerts:
        if now < expires_at:
            valid_manual_alerts.append((alert, expires_at))
            alerts.append(alert)
    global_state.manual_alerts = valid_manual_alerts

    return alerts

@app.post("/alerts")
def add_alert(req: AlertRequest):
    if req.direction not in global_state.directions:
        raise HTTPException(status_code=400, detail="Invalid direction")
    
    new_alert = TrafficAlert(
        id=str(random.randint(10000, 99999)),
        type=req.type,
        message=req.message,
        severity=req.severity,
        timestamp=datetime.datetime.now().isoformat(),
        latitude=0.0,
        longitude=0.0
    )
    expires_at = datetime.datetime.now() + datetime.timedelta(minutes=req.duration_minutes)
    global_state.manual_alerts.append((new_alert, expires_at))
    return {"status": "success", "message": "Alert added successfully", "alert_id": new_alert.id}

@app.get("/logs")
def get_logs():
    if os.path.exists(LOG_FILE):
        with open(LOG_FILE, "r") as f:
            return json.load(f)
    return []

@app.post("/predict", response_model=PredictionResponse)
def predict_traffic(req: PredictRequest):
    pred_count = 0
    is_emergency = req.emergency_vehicle

    if is_emergency:
        pred_count = req.Vehicles
    elif model:
        try:
            input_arr = np.array([[req.Hour, req.Day, req.DayOfWeek, req.Month, req.Vehicles]])
            pred = model.predict(input_arr)[0]
            pred_count = int(round(pred))
        except Exception as e:
            pred_count = req.Vehicles + random.randint(-5, 5)
    else:
        # Fallback/Mock Logic
        pred_count = req.Vehicles + random.randint(-5, 5)

    # limit logic
    pred_count = max(0, pred_count)

    # Update Global State (Distributes load to 4 directions logic)
    global_state.update_from_prediction(pred_count, is_emergency)
    
    # Calculate duration specifically for the 'North' (Primary) approach for the response
    primary_signal_duration = global_state.green_times["North"]

    # Log Prediction
    log_entry = {
        "timestamp": datetime.datetime.now().isoformat(),
        "input": req.dict(),
        "output": {
            "predicted_vehicle_count": pred_count,
            "signal_duration": primary_signal_duration,
            "emergency_override": is_emergency
        }
    }
    append_to_log(log_entry)

    return PredictionResponse(
        predicted_vehicle_count=pred_count,
        signal_duration=primary_signal_duration,
        emergency_override=is_emergency
    )
