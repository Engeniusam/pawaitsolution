from flask import Flask, jsonify, request
import os
import logging
from datetime import datetime

app = Flask(__name__)


logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

@app.route('/')
def health_check():
    return jsonify({
        'status': 'healthy',
        'timestamp': datetime.utcnow().isoformat(),
        'version': os.getenv('APP_VERSION', '1.0.0')
    })

@app.route('/api/data', methods=['GET', 'POST'])
def handle_data():
    if request.method == 'GET':
        return jsonify({
            'message': 'Hello from GCP!',
            'environment': os.getenv('ENVIRONMENT', 'development')
        })
    elif request.method == 'POST':
        data = request.json
        logger.info(f"Received data: {data}")
        return jsonify({
            'received': data,
            'processed_at': datetime.utcnow().isoformat()
        })

if __name__ == '__main__':
    port = int(os.getenv('PORT', 8080))
    app.run(host='0.0.0.0', port=port, debug=False)