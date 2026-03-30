# Scentify

Scentify is a comprehensive Flutter-based mobile application designed to enhance your fragrance discovery journey. It provides personalized perfume recommendations, search functionality, and a community-driven review ecosystem.

## 🌟 Key Features

*   **Personalized Recommendations**: Take a specialized questionnaire to discover perfumes curated just for your scent profile, with a history of your past recommendations.
*   **Authentication & Security**: End-to-end user authentication with login and registration using Firebase Auth, including Google Sign-in support.
*   **Comprehensive Search & Discovery**:
    *   Browse and discover new scents efficiently.
    *   Search by specific brands or particular scent families (floral, woody, citrus, etc.).
*   **Detailed Information & Reviews**: Access in-depth details about each perfume and read user reviews.
*   **User Profiles & Management**:
    *   Manage your profile and review history.
    *   Save and manage your favorite fragrances.
*   **Smooth User Interface**: Built with modern Flutter principles, incorporating smooth carousels, page indicators, and cached images for a fluid experience.

## 🛠️ Technology Stack

Scentify leverages the power of Flutter along with a robust suite of backend and utility libraries:

*   **Frontend Framework**: [Flutter](https://flutter.dev/) (SDK ^3.7.2)
*   **Backend Services (Firebase)**:
    *   `firebase_core`, `firebase_auth`, `firebase_admin` (for authentication and admin tasks)
    *   `cloud_firestore` (for database management)
    *   `firebase_storage` (for handling media assets)
    *   `google_sign_in` (for seamless third-party access)
*   **Local Database**: `sqflite` for storing data natively on the device.
*   **State & Storage**: `shared_preferences` for managing local user states.
*   **UI Components**:
    *   `carousel_slider` & `smooth_page_indicator` for responsive gallery views.
    *   `font_awesome_flutter` & `cupertino_icons` for rich iconography.
    *   `google_fonts` for typography.
    *   `cached_network_image` for performant image loading natively.

## ⚙️ Getting Started

### Prerequisites

*   Install [Flutter](https://docs.flutter.dev/get-started/install)
*   An IDE like Android Studio, VS Code, or IntelliJ.
*   A connected physical device or emulator (iOS or Android).

### Installation Instructions

1.  **Clone the Repository**
    Run the following command in your terminal to clone the project:
    ```bash
    git clone https://github.com/your-username/scentify.git
    cd scentify
    ```

2.  **Fetch Dependencies**
    Get all the necessary packages defined in `pubspec.yaml`:
    ```bash
    flutter pub get
    ```

3.  **Firebase Setup**
    This project relies heavily on Firebase. Make sure `google-services.json` (for Android) and `GoogleService-Info.plist` (for iOS) are correctly configured and placed in their respective target directories.

4.  **Run the Application**
    Deploy the app to your emulator or physical device:
    ```bash
    flutter run
    ```
