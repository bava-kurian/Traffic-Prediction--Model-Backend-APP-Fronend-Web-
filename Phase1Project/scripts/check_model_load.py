import joblib
import os
p = os.path.join('train_xgb', 'xgb_traffic_predictor.pkl')
print('MODEL_PATH ->', p)
print('exists:', os.path.exists(p))
try:
    m = joblib.load(p)
    print('loaded type:', type(m))
except Exception as e:
    print('load_error:', repr(e))
