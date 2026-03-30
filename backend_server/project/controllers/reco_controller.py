# controllers/reco_controller.py
from flask import Blueprint

reco_bp = Blueprint('reco', __name__)

@reco_bp.route('/recommendations', methods=['GET'])
def get_recommendations():
    # Dapatkan rekomendasi parfum untuk user
    pass

@reco_bp.route('/recommendations/<int:reco_id>/feedback', methods=['POST'])
def give_feedback(reco_id):
    # Beri feedback terhadap rekomendasi
    pass