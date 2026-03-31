import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
from sklearn.preprocessing import MinMaxScaler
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
features = ['hour', 'day', 'day_of_week', 'month', 'Vehicles']
if 'Junction' in df.columns:
    features.append('Junction')
X = df[features].values
y = df['Target'].values

# Step 5: Normalize the data
print("[50%] Normalizing data...")
scaler_X = MinMaxScaler()
scaler_y = MinMaxScaler()
X_scaled = scaler_X.fit_transform(X)
y_scaled = scaler_y.fit_transform(y.reshape(-1, 1))

# Step 6: Prepare sequences for LSTM-CNN hybrid
print("[55%] Preparing sequences for LSTM-CNN hybrid model...")
seq_length = 24  # Use 24 hours of data to predict next hour

def create_sequences(X, y, seq_length):
    X_seq, y_seq = [], []
    for i in range(len(X) - seq_length):
        X_seq.append(X[i:i+seq_length])
        y_seq.append(y[i+seq_length])
    return np.array(X_seq), np.array(y_seq)

X_seq, y_seq = create_sequences(X_scaled, y_scaled, seq_length)

# Step 7: Split dataset (80% train, 20% test)
print("[60%] Splitting train and test sets...")
split_idx = int(len(X_seq) * 0.8)
X_train, X_test = X_seq[:split_idx], X_seq[split_idx:]
y_train, y_test = y_seq[:split_idx], y_seq[split_idx:]

# Step 8: Build Hybrid LSTM-CNN Model
print("[70%] Building hybrid LSTM-CNN model...")

# Input layer
input_layer = layers.Input(shape=(seq_length, X_train.shape[2]))

# CNN branch for feature extraction
cnn_branch = layers.Conv1D(filters=64, kernel_size=3, activation='relu', padding='same')(input_layer)
cnn_branch = layers.Conv1D(filters=64, kernel_size=3, activation='relu', padding='same')(cnn_branch)
cnn_branch = layers.MaxPooling1D(pool_size=2)(cnn_branch)
cnn_branch = layers.Dropout(0.2)(cnn_branch)

# LSTM branch for sequence learning
lstm_branch = layers.LSTM(64, return_sequences=True)(input_layer)
lstm_branch = layers.Dropout(0.2)(lstm_branch)
lstm_branch = layers.LSTM(32, return_sequences=False)(lstm_branch)
lstm_branch = layers.Dropout(0.2)(lstm_branch)

# Flatten CNN output for concatenation
cnn_flat = layers.Flatten()(cnn_branch)

# Concatenate CNN and LSTM branches
merged = layers.concatenate([cnn_flat, lstm_branch])

# Dense layers for final prediction
dense1 = layers.Dense(64, activation='relu')(merged)
dense1 = layers.Dropout(0.2)(dense1)
dense2 = layers.Dense(32, activation='relu')(dense1)
output = layers.Dense(1, activation='linear')(dense2)

# Create model
model = keras.Model(inputs=input_layer, outputs=output)

# Compile the model
model.compile(
    optimizer=keras.optimizers.Adam(learning_rate=0.001),
    loss='mse',
    metrics=['mae']
)

# Print model summary
model.summary()

# Step 9: Train the Model
print("[75%] Training hybrid LSTM-CNN model...")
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

# Step 10: Save the Model
print("[85%] Saving model to 'lstm_cnn_traffic_predictor.h5'...")
model.save("lstm_cnn_traffic_predictor.h5")

# Save scalers separately
import joblib
joblib.dump({
    'scaler_X': scaler_X,
    'scaler_y': scaler_y,
    'features': features,
    'seq_length': seq_length
}, "lstm_cnn_scalers.pkl")
print("Model saved successfully!")

# Step 11: Make Predictions
print("[95%] Evaluating model...")
y_pred_scaled = model.predict(X_test, verbose=0)

# Inverse transform predictions
y_pred = scaler_y.inverse_transform(y_pred_scaled)
y_test_actual = scaler_y.inverse_transform(y_test)

# Step 12: Evaluate Model Performance
mae = mean_absolute_error(y_test_actual, y_pred)
mse = mean_squared_error(y_test_actual, y_pred)
rmse = mse ** 0.5
r2 = r2_score(y_test_actual, y_pred)
print(f"\n✅ Model Accuracy (R² Score): {r2 * 100:.2f}%")
print(f"📉 Mean Absolute Error (MAE): {mae:.2f}")
print(f"📉 Root Mean Squared Error (RMSE): {rmse:.2f}")

# Step 13: Visualize Predictions
print("[100%] Plotting predictions...")
plt.figure(figsize=(10, 5))
plt.plot(y_test_actual[:100], label='Actual Vehicle Count', color='blue')
plt.plot(y_pred[:100], label='Predicted Vehicle Count', color='red', linestyle='dashed')
plt.xlabel('Sample Index')
plt.ylabel('Vehicle Count')
plt.title('Actual vs Predicted Vehicle Count (LSTM-CNN Hybrid)')
plt.legend()
plt.tight_layout()
plt.savefig("traffic_predictions_lstm_cnn.png")
print("Plot saved as traffic_predictions_lstm_cnn.png")

