# Traffic Monitoring App

This project consists of a **FastAPI Backend** for data simulation and prediction, and a **Flutter Frontend** for monitoring and alerts.

## Project Structure
- `backend/`: Python FastAPI application.
- `app/`: Flutter mobile application.
- `Phase1Project/`: Existing project components (Model source).

## 1. Backend Setup

The backend serves traffic data, signal timings, and runs the prediction model (or a fallback mock if the model is compatible).

### Prerequisites
- Python 3.8+

### Steps
1. Navigate to the backend directory:
   ```bash
   cd backend
   ```
2. Create and activate a virtual environment (optional but recommended):
   ```bash
   python -m venv venv
   # Windows
   .\venv\Scripts\activate
   # Mac/Linux
   source venv/bin/activate
   ```
3. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```
4. Run the server:
   ```bash
   uvicorn main:app --reload
   ```
   The API will be available at `http://127.0.0.1:8000`.
   You can view the interactive docs at `http://127.0.0.1:8000/docs`.

## 2. Frontend Setup (Flutter App)

The frontend is a mobile app with interfaces for Traffic Administrators, City Planners, and Observers.

### Prerequisites
- Flutter SDK installed ([Install Flutter](https://docs.flutter.dev/get-started/install))
- Android Studio or VS Code with Flutter extensions.

### Steps
1. Navigate to the app directory:
   ```bash
   cd app
   ```
2. Get dependencies:
   ```bash
   flutter pub get
   ```
   *Note: If you run into issues, try `flutter clean` first.*

3. Run the app:
   ```bash
   flutter run
   ```
   Select your device (Emulator or Chrome/Edge for web).

### IMPORTANT: Networking
- **Android Emulator**: The app is configured to connect to `http://127.0.0.1:8000`. On a standard Android emulator, `127.0.0.1` refers to the emulator itself, not the host PC. You must change the `baseUrl` in `lib/services/api_service.dart` to:
  ```dart
  static const String baseUrl = 'http://10.0.2.2:8000';
  ```
- **Physical Device**: Replace `baseUrl` with your PC's local IP address (e.g., `http://192.168.1.100:8000`).
- **Web/iOS Simulator**: `http://127.0.0.1:8000` usually works fine.

## Features
- **Traffic Administrator**: View and monitor signal timings.
- **City Planner**: Input scenarios to predict traffic density and suggested signal timings.
- **Observer**: View real-time traffic status and severity alerts (Accidents, Congestion).
