import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import StandardScaler
from sklearn.metrics import mean_absolute_error, mean_squared_error, r2_score
import tensorflow as tf
from tensorflow import keras
from tensorflow.keras import layers

# Step 1: Load dataset
print("[10%] Loading dataset...")
df = pd.read_csv("traffic.csv")

# Step 2: Preprocess datetime and engineer features
print("[25%] Preprocessing data...")
df['DateTime'] = pd.to_datetime(df['DateTime'])
df['hour'] = df['DateTime'].dt.hour
df['day'] = df['DateTime'].dt.day
df['day_of_week'] = df['DateTime'].dt.dayofweek
df['month'] = df['DateTime'].dt.month

# Optional: Encode 'Junction' as categorical if needed
if 'Junction' in df.columns:
    df['Junction'] = df['Junction'].astype('category').cat.codes

# Drop unnecessary columns
df = df.drop(columns=['ID', 'DateTime'])

# Step 3: Create prediction target (next hour vehicle count)
print("[40%] Creating prediction target...")
df['Target'] = df.groupby('Junction')['Vehicles'].shift(-1)
df.dropna(inplace=True)

# Step 4: Define features and target variable
features = ['hour', 'day', 'day_of_week', 'month']
if 'Junction' in df.columns:
    features.append('Junction')
X = df[features]
y = df['Target']

# Step 5: Scale features
print("[50%] Scaling features...")
scaler_X = StandardScaler()
scaler_y = StandardScaler()
X_scaled = scaler_X.fit_transform(X)
y_scaled = scaler_y.fit_transform(y.values.reshape(-1, 1))

# Step 6: Split dataset (80% train, 20% test)
print("[55%] Splitting train and test sets...")
X_train, X_test, y_train, y_test = train_test_split(X_scaled, y_scaled, test_size=0.2, random_state=42)

# Step 7: Build ANN Model
print("[65%] Building Artificial Neural Network model...")
model = keras.Sequential([
    layers.Dense(128, activation='relu', input_shape=(X_train.shape[1],)),
    layers.Dropout(0.2),
    layers.Dense(64, activation='relu'),
    layers.Dropout(0.2),
    layers.Dense(32, activation='relu'),
    layers.Dense(1, activation='linear')  # Linear for regression
])

# Compile the model
model.compile(
    optimizer=keras.optimizers.Adam(learning_rate=0.001),
    loss='mse',
    metrics=['mae']
)

# Print model summary
model.summary()

# Step 8: Train the Model
print("[70%] Training ANN model...")
early_stopping = keras.callbacks.EarlyStopping(
    monitor='val_loss',
    patience=10,
    restore_best_weights=True
)

history = model.fit(
    X_train, y_train,
    epochs=100,
    batch_size=32,
    validation_split=0.2,
    callbacks=[early_stopping],
    verbose=1
)

# Step 9: Save the Model
print("[85%] Saving model to 'ann_traffic_predictor.h5'...")
model.save("ann_traffic_predictor.h5")

# Save scalers separately
import joblib
joblib.dump({
    'scaler_X': scaler_X,
    'scaler_y': scaler_y,
    'features': features
}, "ann_scalers.pkl")
print("Model saved successfully!")

# Step 10: Make Predictions
print("[95%] Evaluating model...")
y_pred_scaled = model.predict(X_test, verbose=0)

# Inverse transform predictions
y_pred = scaler_y.inverse_transform(y_pred_scaled)
y_test_actual = scaler_y.inverse_transform(y_test)

# Step 11: Evaluate Model Performance
mae = mean_absolute_error(y_test_actual, y_pred)
mse = mean_squared_error(y_test_actual, y_pred)
rmse = mse ** 0.5
r2 = r2_score(y_test_actual, y_pred)
print(f"\n✅ Model Accuracy (R² Score): {r2 * 100:.2f}%")
print(f"📉 Mean Absolute Error (MAE): {mae:.2f}")
print(f"📉 Root Mean Squared Error (RMSE): {rmse:.2f}")

# Step 12: Visualize Predictions
print("[100%] Plotting predictions...")
plt.figure(figsize=(10, 5))
plt.plot(y_test_actual[:100], label='Actual Vehicle Count', color='blue')
plt.plot(y_pred[:100], label='Predicted Vehicle Count', color='red', linestyle='dashed')
plt.xlabel('Sample Index')
plt.ylabel('Vehicle Count')
plt.title('Actual vs Predicted Vehicle Count (ANN)')
plt.legend()
plt.tight_layout()
plt.savefig("traffic_predictions_ann.png")
print("Plot saved as traffic_predictions_ann.png")

