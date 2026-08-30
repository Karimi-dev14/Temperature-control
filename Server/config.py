import os

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DB_NAME = os.path.join(BASE_DIR, "climate_control.db")

MAX_LOG_RECORDS = 180000
PRUNE_DELETE_COUNT = 90000

DEFAULT_SIM800_INTERVAL = 30

SERVER_HOST = "0.0.0.0"
SERVER_PORT = 5000