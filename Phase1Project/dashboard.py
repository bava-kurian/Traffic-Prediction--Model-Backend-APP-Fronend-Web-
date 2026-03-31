import streamlit as st
import time
from streamlit_folium import st_folium
import folium
from streamlit_autorefresh import st_autorefresh

# --- Auto-refresh every second ---
st_autorefresh(interval=1000, limit=None, key="traffic-signal-refresh")

# ---- Traffic Light Icon Function ----
def show_traffic_light_icon(color):
    order = ["red", "yellow", "green"]
    colors = {"red": "🔴", "yellow": "🟡", "green": "🟢"}
    for c in order:
        if c == color:
            st.markdown(f"<div style='font-size:40px;text-align:center;'>{colors[c]}</div>", unsafe_allow_html=True)
        else:
            st.markdown(f"<div style='font-size:40px;text-align:center;'>⚫</div>", unsafe_allow_html=True)

st.set_page_config(page_title="TrafficSense Signal Simulator", layout="wide")
st.title("TrafficSense: Live Traffic Signal & Map Demo")

col1, col2 = st.columns(2)
with col1:
    st.subheader("Time Details")
    hour = st.slider("Hour of Day", 0, 23, 11)
    day = st.slider("Day", 1, 31, 19)
    day_of_week = st.slider("Day of Week", 0, 6, 3)
    month = st.slider("Month", 1, 12, 11)
with col2:
    st.subheader("Vehicle Counts")
    north_vehicles = st.slider("Northbound", 0, 100, 25)
    east_vehicles = st.slider("Eastbound", 0, 100, 40)
    south_vehicles = st.slider("Southbound", 0, 100, 16)
    west_vehicles = st.slider("Westbound", 0, 100, 32)
    emergency_present = st.checkbox("Emergency Vehicle Detected", False)

model_name = st.selectbox("Choose ML Model", 
                         ["Random Forest", "XGBoost", "SVM", "ANN", "LSTM", "LSTM-CNN"])

# Button to start/restart simulation
if "simulation_on" not in st.session_state:
    st.session_state.simulation_on = False
if "phase_idx" not in st.session_state:
    st.session_state.phase_idx = 0
if "cycle_start" not in st.session_state:
    st.session_state.cycle_start = time.time()

if st.button("Predict Traffic"):
    st.session_state.simulation_on = True
    st.session_state.phase_idx = 0
    st.session_state.cycle_start = time.time()

# ---- Signal Timings ----
def predict_green_time(vehicle_count, emergency=False):
    if emergency:
        return 90
    return min(90, max(10, vehicle_count * 2))
signal_times = {
    "North": predict_green_time(north_vehicles, emergency_present),
    "East": predict_green_time(east_vehicles, emergency_present),
    "South": predict_green_time(south_vehicles, emergency_present),
    "West": predict_green_time(west_vehicles, emergency_present)
}

phases = ["North", "East", "South", "West"]

if st.session_state.simulation_on:
    cur_phase = phases[st.session_state.phase_idx]
    green_duration = signal_times[cur_phase]
    yellow_duration = 3

    elapsed = int(time.time() - st.session_state.cycle_start)

    if elapsed < green_duration:
        cur_light = "green"
        phase_remaining = green_duration - elapsed
        cur_display = f"{cur_phase}: Green ({phase_remaining} sec left)"
    elif elapsed < green_duration + yellow_duration:
        cur_light = "yellow"
        phase_remaining = green_duration + yellow_duration - elapsed
        cur_display = f"{cur_phase}: Yellow ({phase_remaining} sec left)"
    else:
        # Move to next phase
        st.session_state.phase_idx = (st.session_state.phase_idx + 1) % len(phases)
        st.session_state.cycle_start = time.time()
        st.experimental_rerun()

    st.markdown(f"## Current Signal Phase: {cur_phase} [{cur_light.upper()}]")
    st.info(cur_display)

    # ---- Traffic Light UI ----
    col_west, col_ped1, col_south, col_ped2, col_east, col_north = st.columns([1.2,0.5,1.2,0.5,1.2,1.2])
    approaches = {"West": col_west, "South": col_south, "East": col_east, "North": col_north}
    for d in phases:
        with approaches[d]:
            st.markdown(f"<b>{d} Approach</b>", unsafe_allow_html=True)
            color = cur_light if d == cur_phase else "red"
            show_traffic_light_icon(color)

    with col_ped1:
        st.markdown("PL<br>Pedestrian Signal", unsafe_allow_html=True)
        st.markdown("<div style='font-size:40px;text-align:center;'>🟡</div>", unsafe_allow_html=True)
    with col_ped2:
        st.markdown("PL<br>Pedestrian Signal", unsafe_allow_html=True)
        st.markdown("<div style='font-size:40px;text-align:center;'>🔴</div>", unsafe_allow_html=True)

    # ---- Map Display ----
    st.markdown("---")
    st.header("Intersection Map & Traffic Visualization")
    INTERSECTION_LAT = 28.6139
    INTERSECTION_LON = 77.2090

    m = folium.Map(location=[INTERSECTION_LAT, INTERSECTION_LON], zoom_start=16)
    folium.Marker(
        [INTERSECTION_LAT + 0.0002, INTERSECTION_LON],
        popup=f"North: {north_vehicles} vehicles\nGreen: {signal_times['North']} sec",
        icon=folium.Icon(color="blue")
    ).add_to(m)
    folium.Marker(
        [INTERSECTION_LAT, INTERSECTION_LON + 0.0002],
        popup=f"East: {east_vehicles} vehicles\nGreen: {signal_times['East']} sec",
        icon=folium.Icon(color="green")
    ).add_to(m)
    folium.Marker(
        [INTERSECTION_LAT - 0.0002, INTERSECTION_LON],
        popup=f"South: {south_vehicles} vehicles\nGreen: {signal_times['South']} sec",
        icon=folium.Icon(color="red")
    ).add_to(m)
    folium.Marker(
        [INTERSECTION_LAT, INTERSECTION_LON - 0.0002],
        popup=f"West: {west_vehicles} vehicles\nGreen: {signal_times['West']} sec",
        icon=folium.Icon(color="orange")
    ).add_to(m)

    st_folium(m, width=700, height=500)
else:
    st.info("Set your inputs, then click 'Predict Traffic' to start the live simulation.")

st.markdown("---")
st.write("• Traffic input, ML model selection, and live intersection simulation in one dashboard.\n• Active phase and time remain visible. Lights and map update automatically. Press Predict Traffic to restart with new values.")
