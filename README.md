# SCENTIFY - Perfume Recommendation App & Management System

Scentify is a comprehensive full-stack application designed to enhance your fragrance discovery journey. It provides an intelligent, personalized perfume recommendation system, search functionality, and a seamless mobile experience.

This system consists of two main components:
1. **Frontend (Flutter Mobile App)**: The primary gateway for users to discover, review, and get recommendations.
2. **Backend (Flask Server)**: Provides RESTful APIs, powers the ML-based recommendation engine, and offers an administrative web dashboard for catalog management.

---

## 📱 Frontend (Flutter Mobile App)

The mobile application serves as the primary gateway for users to discover, search, and review perfumes.

### ✨ Key Mobile Features
*   **Personalized Recommendations**: Take a specialized questionnaire to discover perfumes curated just for your scent profile, with a history of your past recommendations.
*   **Comprehensive Search & Discovery**:
    *   Browse and discover new scents efficiently.
    *   Search by specific brands or particular scent profiles (floral, woody, citrus, etc.).
*   **Detailed Information & Reviews**: Access in-depth details about each perfume and read user reviews.
*   **User Profiles & Management**: Manage your profile, review history, and save favorite fragrances.
*   **Smooth User Interface**: Built with modern Flutter principles, incorporating smooth carousels, page indicators, and cached images for a fluid experience.

### 🛠️ Mobile Technology Stack
*   **Frontend Framework**: [Flutter](https://flutter.dev/) (SDK ^3.7.2)
*   **State & Storage**: `shared_preferences`, `sqflite` (local database)
*   **Backend Services**: Firebase Core, Auth, Firestore, and Storage.
*   **UI Components**: `carousel_slider`, `smooth_page_indicator`, `font_awesome_flutter`, `google_fonts`, `cached_network_image`.

---

## ⚙️ Backend Server & Recommendation API (`/backend_server`)

The Flask-based backend manages the perfume catalog and provides intelligent, personalized perfume recommendations. It uses Content-Based Filtering (CBF) and Cosine Similarity to suggest the best perfumes to users based on their preferences such as scent, occasion, budget, and demographic.

### ✨ Key Backend Features

*   **Advanced Recommendation Engine**
    *   **Content-Based Filtering (CBF)**: Recommends perfumes based on item attributes.
    *   **Cosine Similarity**: Calculates the exact match similarity between user preferences and perfume characteristics.
    *   **Weighted Scoring System**: Prioritizes different attributes during recommendation (Aroma 40%, Occasion 15%, Gender & Longevity 10% each, Concentration & Price Proximity 10% each, Age Range 5%).
*   **Comprehensive Perfume Management (Admin/Staff)**
    *   **CRUD Operations**: Full dashboard to Create, Read, Update, and Delete perfume listings.
    *   **Dynamic Links**: Support for multiple marketplace links and offline store locations stored as JSON.
    *   **Official Website Field**: Smart toggling allowing admins to mark missing official websites explicitly.
*   **Secure Firebase Authentication**
    *   **Login & Sessions**: Securely handles user credentials using Google Identity Toolkit and protects administrative routes.
*   **RESTful API Endpoints**
    *   Fetch full catalog, search by brand, search by aroma.
    *   `/rekomendasi_parfum`: POST endpoint evaluating a user's complex criteria to return a ranked list of matched perfumes.

### 🛠️ Backend Technology Stack
*   **Backend Framework**: Python / Flask
*   **Database**: MySQL (accessed via `pymysql`)
*   **Authentication**: Firebase Admin SDK & Firebase REST API
*   **Machine Learning / Logic**: `scikit-learn` (Cosine Similarity, CountVectorizer), `numpy`
*   **Frontend Templating**: HTML/CSS/JS with Jinja2 Templates
*   **Cross-Origin**: `flask-cors`

---

## 🚀 Setup Instructions

To run the full stack, you will need to start both the backend server and the frontend mobile environment.

### 1. Prerequisites
*   **Flutter IDE & SDK**: Installed and configured for Android/iOS.
*   **Python 3.8+**
*   **MySQL Server**: Running locally or remotely (create a database named `parfum_app1`).
*   **Firebase Project**: With Authentication enabled.

### 2. Backend Installation (`/backend_server`)
1.  Navigate to the backend directory:
    ```bash
    cd backend_server
    ```
2.  Create and activate a virtual environment (Recommended):
    ```bash
    python -m venv .venv
    # On Windows:
    .venv\Scripts\activate
    # On Mac/Linux:
    source .venv/bin/activate
    ```
3.  Install dependencies:
    ```bash
    pip install -r requirements.txt
    ```
4.  **Database Configuration**:
    *   Import your SQL schema into the `parfum_app1` database.
    *   Ensure your MySQL credentials in `project/app.py` match your local setup configuration.
5.  **Firebase Setup**:
    *   Download your Firebase Admin SDK Private Key JSON file.
    *   Save it in the `backend_server/project/` directory as `firebase_admin.json`.
    *   Update `FIREBASE_API_KEY` in `app.py` if necessary for REST Auth.
6.  **Run the application**:
    ```bash
    python project/app.py
    # or
    flask run
    ```
    The server will be available at `http://127.0.0.1:5000/`.

### 3. Frontend Installation (Root Directory)
1.  From the root directory, fetch dependencies:
    ```bash
    flutter pub get
    ```
2.  **Firebase Setup**: Ensure your `google-services.json` (Android) and `GoogleService-Info.plist` (iOS) are correctly configured and placed in their respective target directories.
3.  Run the application on an emulator or physical device:
    ```bash
    flutter run
    ```

## 📂 Project Structure

*   `/lib` - Core Flutter application codebase.
*   `/backend_server` - Core Python backend directory.
    *   `project/app.py` - Flask routing, ML scoring logic, and database interactions.
    *   `project/templates/` - Jinja2 HTML views for the dashboard and authentication.
    *   `project/firebase_admin.json` - Firebase credentials (**DO NOT commit**).
    *   `WEBSITE_FIELD_FEATURE.md` - Technical documentation of granular website field feature tracking.
