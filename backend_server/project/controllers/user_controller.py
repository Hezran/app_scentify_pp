# controllers/user_controller.py
from flask import Blueprint

user_bp = Blueprint('user', __name__)

@user_bp.route('/preferences', methods=['GET', 'POST'])
def manage_preferences():
    # Get atau update preferensi pengguna
    pass

@user_bp.route('/collection', methods=['GET', 'POST', 'DELETE'])
def manage_collection():
    # Kelola koleksi parfum pengguna
    pass