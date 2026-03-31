import requests

url = "http://127.0.0.1:8000/predict_signal_time"
data = {
    "Hour": 14,
    "Day": 6,
    "DayOfWeek": 2,
    "Month": 11,
    "Vehicles": 20
}

try:
    response = requests.post(url, json=data, timeout=5)
    # Print status and JSON body (if any)
    print(f"Status code: {response.status_code}")
    try:
        print(response.json())
    except ValueError:
        print(response.text)
except requests.exceptions.RequestException as e:
    print(f"Request failed: {e}")
