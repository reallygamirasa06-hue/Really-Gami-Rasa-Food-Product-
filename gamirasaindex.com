<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Really Gamirasa Spices - High-End E-commerce</title>
    <!-- Load Tailwind CSS -->
    <script src="https://cdn.tailwindcss.com"></script>
    <!-- Load Phosphor Icons (for icons) -->
    <script src="https://unpkg.com/@phosphor-icons/web@2.1.1/dist/p.js"></script>
    <style>
        /* A. CORE DESIGN & BRANDING */
        :root {
            --color-navy: #0A1931; /* Deep Navy Blue */
            --color-gold: #B87333; /* Copper/Gold Accent */
            --color-white: #FFFFFF; /* Crisp White */
            --color-overlay: rgba(10, 25, 49, 0.7); /* Navy Overlay (70% opacity) */
        }
        body {
            font-family: 'Inter', sans-serif;
            background-color: var(--color-white);
        }

        /* B. WEBSITE STRUCTURE & CONTENT - Background Rule Simulation */
        /* යාවත්කාලීන කළ පසුබිම: නව කුළුබඩු පසුබිම යොදා ඇත */
        .background-image-base {
            /* High-quality spice photo URL used as placeholder */
            background-image: url('https://images.unsplash.com/photo-1542476722-6e2d97321520?q=80&w=2670&auto=format&fit=crop&ixlib=rb-4.0.3&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D');
            background-size: cover;
            background-position: center;
            background-attachment: fixed; /* හොඳ පෙනුමක් සඳහා */
        }

        /* Homepage Background: Use the uploaded image with a Navy Blue Overlay (low opacity 70%). */
        #homepage {
            @apply background-image-base;
            background-blend-mode: multiply;
            background-color: var(--color-overlay); /* 70% Navy Overlay */
        }
        /* Store Background: Use the uploaded image with a Low Opacity Overlay (Simulated darker overlay 85%). */
        #store {
            @apply background-image-base;
            background-blend-mode: multiply;
            background-color: rgba(10, 25, 49, 0.85); /* 85% Navy Overlay (Darker simulation) */
        }
        /* Our Story Background: Use the uploaded image with a Navy Blue Overlay (Standard 70%). */
        #our-story {
            @apply background-image-base;
            background-blend-mode: multiply;
            background-color: var(--color-overlay); /* 70% Navy Overlay */
        }

        .gold-text {
            color: var(--color-gold);
        }
        .navy-bg {
            background-color: var(--color-navy);
        }
        .gold-border {
            border-color: var(--color-gold);
        }
        .whatsapp-btn {
            z-index: 100;
            position: fixed;
            bottom: 2rem;
            right: 2rem;
            transition: transform 0.2s, box-shadow 0.2s;
            box-shadow: 0 4px 12px rgba(0, 0, 0, 0.3);
        }
        .whatsapp-btn:hover {
            transform: scale(1.05);
            box-shadow: 0 6px 16px rgba(0, 0, 0, 0.4);
        }
        .product-packet-mock {
            width: 100px;
            height: 140px;
            background: linear-gradient(45deg, #f0f0f0, #e0e0e0);
            border: 2px solid var(--color-gold);
            display: flex;
            align-items: center;
            justify-content: center;
            flex-direction: column;
            border-radius: 8px;
            box-shadow: 0 4px 6px rgba(0,0,0,0.1);
        }
    </style>
    <!-- Firebase Initialization and Imports -->
    <script type="module">
        import { initializeApp } from "https://www.gstatic.com/firebasejs/11.6.1/firebase-app.js";
        import { getAuth, signInAnonymously, signInWithCustomToken, onAuthStateChanged } from "https://www.gstatic.com/firebasejs/11.6.1/firebase-auth.js";
        import { getFirestore, doc, setDoc, onSnapshot, runTransaction } from "https://www.gstatic.com/firebasejs/11.6.1/firebase-firestore.js";

        // වැදගත්: Canvas පරිසරය මඟින් සපයන ලද ගෝලීය විචල්‍යයන් භාවිතා කරන්න
        const appId = typeof __app_id !== 'undefined' ? __app_id : 'default-app-id';
        const firebaseConfig = typeof __firebase_config !== 'undefined' ? JSON.parse(__firebase_config) : null;
        const initialAuthToken = typeof __initial_auth_token !== 'undefined' ? __initial_auth_token : null;

        let db, auth, userId = 'loading';
        let cartItems = {}; // Cart state: {productId: {item: productData, quantity: X}}
        let isAuthReady = false;

        if (firebaseConfig) {
            try {
                // setLogLevel('debug'); // නිදොස් කිරීම සඳහා
                const app = initializeApp(firebaseConfig);
                db = getFirestore(app);
                auth = getAuth(app);

                // 1. Initial Authentication
                onAuthStateChanged(auth, async (user) => {
                    if (user) {
                        userId = user.uid;
                        console.log("Firebase Auth State Changed: Logged in as:", userId);
                    } else {
                        // user සොයා නොගතහොත් නිර්නාමිකව පිවිසෙන්න
                        if (initialAuthToken) {
                            await signInWithCustomToken(auth, initialAuthToken).catch(e => {
                                console.error("Custom Token Sign-in Failed:", e);
                            });
                        } else {
                            await signInAnonymously(auth).catch(e => {
                                console.error("Anonymous Sign-in Failed:", e);
                            });
                        }
                        // After sign-in, onAuthStateChanged will be called again with a user.
                    }

                    if (user || (auth.currentUser && !isAuthReady)) {
                        userId = auth.currentUser.uid;
                        isAuthReady = true;
                        window.gemirasaApp.initApp(userId);
                    }
                });

            } catch (error) {
                console.error("Firebase Initialization Error:", error);
                window.gemirasaApp.initApp('anonymous-error'); // Fallback
            }
        } else {
            console.warn("Firebase config not available. Running in local state mode.");
            window.gemirasaApp.initApp('anonymous-local'); // Fallback
        }

        // Firestore Paths
        const getCartRef = (uid) => doc(db, 'artifacts', appId, 'users', uid, 'cart', 'currentCart');

        // Firestore/Cart Logic
        window.gemirasaApp.initApp = (uid) => {
            const userIdDisplay = document.getElementById('user-id-display');
            if (userIdDisplay) {
                userIdDisplay.textContent = `User ID: ${uid}`;
            }

            if (isAuthReady && db) {
                // Set up real-time cart listener
                const cartRef = getCartRef(uid);

                onSnapshot(cartRef, (docSnap) => {
                    const cartData = docSnap.data();
                    if (cartData && cartData.items) {
                        cartItems = cartData.items;
                        window.gemirasaApp.renderCart();
                        console.log("Cart updated from Firestore.");
                    } else {
                        cartItems = {};
                        window.gemirasaApp.renderCart();
                        console.log("Cart initialized/cleared in Firestore.");
                    }
                }, (error) => {
                    console.error("Error listening to cart:", error);
                });
            }

            // Global functions
            window.gemirasaApp.addToCart = async (product) => {
                if (!isAuthReady || !db) {
                    window.gemirasaApp.showModal('දත්ත සමුදාය සූදානම් නැත', 'මිලදී ගැනීම සඳහා පිවිසීම අවසන් වන තුරු කරුණාකර රැඳී සිටින්න.');
                    return;
                }

                const cartRef = getCartRef(userId);

                try {
                    await runTransaction(db, async (transaction) => {
                        const cartDoc = await transaction.get(cartRef);

                        let currentItems = cartDoc.exists() && cartDoc.data().items ? cartDoc.data().items : {};
                        const key = product.id; // Use product ID as the key
                        const currentQty = currentItems[key] ? currentItems[key].quantity : 0;

                        currentItems[key] = {
                            item: product,
                            quantity: currentQty + 1
                        };

                        transaction.set(cartRef, { items: currentItems }, { merge: true });
                        console.log(`Added ${product.name} to cart.`);
                        window.gemirasaApp.showModal('සාර්ථකයි!', `${product.name} කරත්තයට එක් කරන ලදී.`, 'navy-bg');
                    });
                } catch (e) {
                    console.error("Transaction failed: ", e);
                    window.gemirasaApp.showModal('දෝෂයකි', 'කරත්තයට එක් කිරීමේදී දෝෂයක් සිදුවිය.');
                }
            };

            window.gemirasaApp.clearCart = async () => {
                if (!isAuthReady || !db) {
                    window.gemirasaApp.showModal('දත්ත සමුදාය සූදානම් නැත', 'මෙම මෙහෙයුම සිදු කිරීමට පිවිසීම අවශ්‍ය වේ.');
                    return;
                }
                const cartRef = getCartRef(userId);
                try {
                    await setDoc(cartRef, { items: {} });
                    window.gemirasaApp.showModal('කරත්තය හිස් කරන ලදී', 'ඔබගේ සාප්පු කරත්තය හිස් කර ඇත.');
                } catch (e) {
                    console.error("Error clearing cart:", e);
                    window.gemirasaApp.showModal('දෝෂයකි', 'කරත්තය හිස් කිරීමේදී දෝෂයක් සිදුවිය.');
                }
            };

            window.gemirasaApp.renderCart = () => {
                const cartContainer = document.getElementById('cart-items-container');
                const cartCountElement = document.getElementById('cart-count');
                const cartTotalElement = document.getElementById('cart-total');
                const emptyCartMessage = document.getElementById('empty-cart-message');

                if (!cartContainer || !cartCountElement || !cartTotalElement) return;

                let total = 0;
                let itemCount = 0;
                cartContainer.innerHTML = '';

                if (Object.keys(cartItems).length === 0) {
                    emptyCartMessage.style.display = 'block';
                } else {
                    emptyCartMessage.style.display = 'none';
                    Object.values(cartItems).forEach(cartItem => {
                        const item = cartItem.item;
                        const quantity = cartItem.quantity;
                        const itemTotal = parseFloat(item.price) * quantity;
                        total += itemTotal;
                        itemCount += quantity;

                        cartContainer.innerHTML += `
                            <div class="flex justify-between items-center py-2 border-b border-gray-100">
                                <div class="flex flex-col">
                                    <span class="font-semibold text-gray-800">${item.name} (${item.weight})</span>
                                    <span class="text-sm text-gray-500">LKR ${parseFloat(item.price).toFixed(2)} x ${quantity}</span>
                                </div>
                                <span class="font-bold text-gray-900">LKR ${itemTotal.toFixed(2)}</span>
                            </div>
                        `;
                    });
                }

                cartCountElement.textContent = itemCount;
                cartTotalElement.textContent = `LKR ${total.toFixed(2)}`;
            };

            // Initial cart render on load
            window.gemirasaApp.renderCart();
        };

        // Navigation and Modal Functions
        window.gemirasaApp.showView = (viewId) => {
            document.querySelectorAll('.view-section').forEach(section => {
                section.classList.add('hidden');
            });
            document.getElementById(viewId).classList.remove('hidden');

            document.querySelectorAll('header a').forEach(link => {
                link.classList.remove('border-b-2', 'gold-border');
            });
            const activeLink = document.querySelector(`a[onclick*='${viewId}']`);
            if (activeLink) {
                activeLink.classList.add('border-b-2', 'gold-border');
            }
        };

        window.gemirasaApp.showModal = (title, message, buttonClass = 'bg-gray-500') => {
            const modal = document.getElementById('app-modal');
            document.getElementById('modal-title').textContent = title;
            document.getElementById('modal-message').textContent = message;
            
            const closeButton = document.getElementById('modal-close-button');
            closeButton.className = `w-full text-white py-2 rounded-lg hover:opacity-90 ${buttonClass}`;
            
            modal.classList.remove('hidden');
            modal.classList.add('flex');
            document.getElementById('product-details-modal').classList.add('hidden');
            document.body.classList.add('overflow-hidden'); // Disable scroll
        };

        window.gemirasaApp.closeModal = () => {
            const modal = document.getElementById('app-modal');
            const detailModal = document.getElementById('product-details-modal');
            modal.classList.add('hidden');
            modal.classList.remove('flex');
            detailModal.classList.add('hidden');
            detailModal.classList.remove('flex');
            document.body.classList.remove('overflow-hidden'); // Enable scroll
        };

        window.gemirasaApp.checkout = () => {
             if (Object.keys(cartItems).length === 0) {
                window.gemirasaApp.showModal('කරත්තය හිස්ය', 'කරුණාකර ඇණවුම් කිරීමට පෙර අයිතම කිහිපයක් එක් කරන්න.', 'bg-red-500');
                return;
            }
            // ගෙවීම් අනුකරණය
            window.gemirasaApp.showModal('ගෙවීම සාර්ථකයි!', 'ගෙවීම සාර්ථක ලෙස අනුකරණය කරන ලදී (කාඩ්පත් ගෙවීම පමණි!). ඔබගේ ඇණවුම සකස් කරමින් පවතී.', 'bg-green-600');
            window.gemirasaApp.clearCart();
            window.gemirasaApp.showView('homepage');
        };

        window.gemirasaApp.showProductDetails = (productId) => {
            const product = productData.find(p => p.id === productId);
            if (!product) {
                window.gemirasaApp.showModal('දෝෂයකි', 'නිෂ්පාදන තොරතුරු සොයාගත නොහැක.');
                return;
            }

            const modal = document.getElementById('product-details-modal');
            document.getElementById('detail-title').textContent = product.name;
            document.getElementById('detail-weight').textContent = `ප්‍රමාණය: ${product.weight}`;
            document.getElementById('detail-price').textContent = `LKR ${product.price.toFixed(2)}`;
            document.getElementById('detail-description').textContent = product.description;
            document.getElementById('detail-category').textContent = `ප්‍රවර්ගය: ${product.category}`;
            
            const detailImage = document.getElementById('detail-image');
            detailImage.src = getProductImage(product.category);

            const addToCartBtn = document.getElementById('detail-add-to-cart');
            const isOutOfStock = product.stockStatus === 'Out of Stock';
            addToCartBtn.textContent = isOutOfStock ? 'තොග අවසන්ය' : 'කරත්තයට එක් කරන්න';
            addToCartBtn.disabled = isOutOfStock;
            addToCartBtn.className = `w-full text-white font-bold py-3 rounded-lg transition duration-200 ${isOutOfStock ? 'bg-gray-500 cursor-not-allowed' : 'navy-bg hover:opacity-90'}`;
            
            // Set the product data onto the button for use by the click handler
            addToCartBtn.onclick = () => {
                if (!isOutOfStock) {
                    window.gemirasaApp.addToCart(product);
                    window.gemirasaApp.closeModal(); // Close detail modal after adding
                }
            };

            modal.classList.remove('hidden');
            modal.classList.add('flex');
            document.body.classList.add('overflow-hidden'); // Disable scroll
        };


        // Initial view setup
        document.addEventListener('DOMContentLoaded', () => {
            window.gemirasaApp.showView('homepage');
        });

    </script>
</head>
<body class="bg-white text-gray-900 min-h-screen flex flex-col">

    <!-- C. Floating WhatsApp Button (Ordering Channel) -->
    <a href="https://wa.me/94761981818" target="_blank" class="whatsapp-btn bg-green-500 text-white rounded-full p-4 flex items-center justify-center space-x-2 text-lg font-bold">
        <i class="ph ph-whatsapp-logo text-3xl"></i>
        <span class="hidden sm:inline">WhatsApp Order (0761981818)</span>
    </a>

    <!-- A. CORE DESIGN & BRANDING - Header -->
    <header class="navy-bg text-white shadow-lg sticky top-0 z-50">
        <div class="container mx-auto px-4 py-4 flex justify-between items-center max-w-7xl">
            <!-- Logo & Brand Name -->
            <div class="flex items-center space-x-2 cursor-pointer" onclick="window.gemirasaApp.showView('homepage')">
                <div class="h-10 w-10">
                    <!-- ලාංඡනය: පළමු උඩුගත කළ ඡායාරූපය -->
                    <img src="uploaded:Untitled design (1).jpg-fdea0915-df4d-4e3b-88c5-1084dd66352d"
                         alt="Really Gamirasa Spices Logo"
                         class="h-full w-full object-contain rounded-lg border-2 border-white p-1 bg-white">
                </div>
                <h1 class="text-xl font-bold tracking-wider">Really Gamirasa Spices</h1>
            </div>

            <!-- Navigation -->
            <nav class="flex space-x-6 text-sm sm:text-base font-semibold">
                <a href="#" class="pb-1 hover:gold-border" onclick="window.gemirasaApp.showView('homepage')">මුල් පිටුව</a>
                <a href="#" class="pb-1 hover:gold-border" onclick="window.gemirasaApp.showView('store')">වෙළඳසැල</a>
                <a href="#" class="pb-1 hover:gold-border" onclick="window.gemirasaApp.showView('our-story')">අපේ කතාව</a>
                <a href="#" class="pb-1 hover:gold-border" onclick="window.gemirasaApp.showView('checkout')">
                    කරත්තය (<span id="cart-count">0</span>)
                </a>
            </nav>
        </div>
    </header>

    <!-- Main Content Area -->
    <main class="flex-grow">
        <!-- User ID Display (MANDATORY for Firebase) -->
        <div id="user-id-display" class="navy-bg text-xs text-gray-300 py-1 px-4 text-center">Loading User ID...</div>

        <!-- Homepage View -->
        <section id="homepage" class="view-section h-screen flex items-center justify-center p-8 text-white">
            <div class="text-center p-8 bg-black bg-opacity-40 rounded-xl shadow-2xl max-w-3xl">
                <h2 class="text-5xl md:text-7xl font-extrabold mb-4 gold-text">
                    ලක්දිව සුවඳ
                </h2>
                <p class="text-xl md:text-2xl mb-8 font-light">
                    සුවඳ සහ පිරිසිදුකමෙන් අනූන උසස් තත්ත්වයේ කුළුබඩු සහ අමුද්‍රව්‍ය අත්විඳින්න.
                </p>
                <button onclick="window.gemirasaApp.showView('store')" class="bg-white text-gray-900 font-bold py-3 px-8 rounded-full hover:bg-gray-200 transition duration-300 transform hover:scale-105 shadow-lg">
                    සියලුම නිෂ්පාදන 130 මිලදී ගන්න
                </button>
            </div>
        </section>

        <!-- Store View (Product Inventory) -->
        <section id="store" class="view-section hidden min-h-screen p-8">
            <div class="container mx-auto max-w-7xl">
                <h2 class="text-5xl font-extrabold text-white text-center mb-12 pt-8">
                    වෙළඳසැල් ඉන්වෙන්ටරි (සියලුම අයිතම 130)
                </h2>
                <!-- D. PRODUCT INVENTORY & PRICING (සියලුම අයිතම 130) -->
                <div id="product-grid" class="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-5 xl:grid-cols-6 gap-6 pb-16">
                    <!-- Products will be injected here by JavaScript -->
                </div>
            </div>
        </section>

        <!-- Our Story View -->
        <section id="our-story" class="view-section hidden min-h-screen flex items-center justify-center p-8 text-white">
            <div class="max-w-4xl p-8 bg-black bg-opacity-40 rounded-xl shadow-2xl">
                <h2 class="text-4xl font-extrabold gold-text mb-6">අපේ කතාව</h2>
                <p class="text-lg mb-4 font-light">
                    Really Gamirasa Spices ආරම්භ කළේ ගුණාත්මකභාවය සහ පිරිසිදුකම වෙනුවෙන් වූ කැපවීමෙනි. විශිෂ්ට කෑමක් ආරම්භ වන්නේ විශිෂ්ට අමුද්‍රව්‍ය වලින් බව අප විශ්වාස කරමු. ලක්දිව සූර්ය රශ්මියෙන් නෑවුණු කෙත් වලින්, අපි අද්විතීය නිෂ්පාදන 130 ක් ඉතා සූක්ෂම ලෙස තෝරාගෙන සකස් කරන්නෙමු, සෑම පැකට්ටුවක්ම අව්‍යාජ සහ පොහොසත් සූපශාස්ත්‍ර අත්දැකීමක් ලබා දෙන බව සහතික කරමු.
                </p>
                <h3 class="text-2xl font-bold mt-8 mb-4 gold-text">අමතන්න සහ ස්ථානය</h3>
                <p class="text-md font-light">
                    <strong>ලිපිනය:</strong> No, 114/1 කැප්පිටිවලාන, බාදුරාගොඩ ශ්‍රී ලංකා
                </p>
                <p class="text-md font-light">
                    <strong>විද්‍යුත් තැපෑල:</strong> reallygamirasa06@gmail.com
                </p>
                <p class="text-md font-light">
                    <strong>දුරකථන:</strong> 0765384574 / 0761981818
                </p>
            </div>
        </section>

        <!-- Checkout View -->
        <section id="checkout" class="view-section hidden min-h-screen p-8 bg-gray-50">
            <div class="container mx-auto max-w-3xl py-12">
                <h2 class="text-4xl font-extrabold text-gray-900 mb-8 text-center">ඔබේ කරත්තය සහ Checkout</h2>

                <!-- Payment Restriction (CRITICAL) -->
                <div class="bg-red-100 border border-red-400 text-red-700 px-4 py-3 rounded-xl mb-8" role="alert">
                    <strong class="font-bold">ගෙවීම් සීමාව:</strong>
                    <span class="block sm:inline"> භාණ්ඩ ලැබුණු පසු මුදල් ගෙවීම (CASH ON DELIVERY) දැඩි ලෙස පිළිගනු නොලැබේ. කාඩ්පත් ගෙවීම් පමණි (Visa/Mastercard/Amex).</span>
                </div>

                <div class="bg-white rounded-xl shadow-xl p-6">
                    <h3 class="text-2xl font-semibold mb-4 border-b pb-2">ඇණවුම් සාරාංශය</h3>
                    <div id="cart-items-container" class="space-y-4 min-h-[100px]">
                        <!-- Cart Items will be rendered here -->
                    </div>
                    <p class="text-gray-500 italic text-center pt-4" id="empty-cart-message">ඔබේ කරත්තය හිස්ය.</p>

                    <div class="mt-6 pt-4 border-t-2 border-dashed navy-bg border-opacity-30">
                        <div class="flex justify-between items-center text-2xl font-bold">
                            <span>එකතුව:</span>
                            <span id="cart-total" class="gold-text">LKR ${0.00.toFixed(2)}</span>
                        </div>
                    </div>

                    <div class="mt-8 space-y-4">
                        <button onclick="window.gemirasaApp.checkout()" class="w-full bg-green-600 text-white font-bold py-3 rounded-lg hover:bg-green-700 transition duration-300 shadow-md">
                            කාඩ්පත් ගෙවීම තහවුරු කරන්න (අනුකරණය කරන ලදී)
                        </button>
                        <button onclick="window.gemirasaApp.clearCart()" class="w-full bg-gray-300 text-gray-800 font-bold py-3 rounded-lg hover:bg-gray-400 transition duration-300">
                            කරත්තය හිස් කරන්න
                        </button>
                    </div>
                </div>
            </div>
        </section>
    </main>

    <!-- Footer -->
    <footer class="navy-bg text-gray-300 p-6 text-center text-sm">
        &copy; 2025 Really Gamirasa Spices. | Navy Blue, White, සහ Gold තේමාවෙන් නිර්මාණය කර ඇත.
        <div class="mt-2">
            අමතන්න: reallygamirasa06@gmail.com | 0765384574 / 0761981818
        </div>
    </footer>

    <!-- E. General Modal for Alerts (No alert() allowed) -->
    <div id="app-modal" class="hidden fixed inset-0 bg-black bg-opacity-50 items-center justify-center z-[200]">
        <div class="bg-white p-8 rounded-xl max-w-sm w-full shadow-2xl">
            <h3 id="modal-title" class="text-2xl font-bold mb-4 gold-text"></h3>
            <p id="modal-message" class="text-gray-700 mb-6"></p>
            <button id="modal-close-button" onclick="window.gemirasaApp.closeModal()" class="w-full text-white py-2 rounded-lg hover:opacity-90 navy-bg">Close</button>
        </div>
    </div>

    <!-- F. NEW: Product Details Modal (for image and description) -->
    <div id="product-details-modal" class="hidden fixed inset-0 bg-black bg-opacity-70 items-center justify-center z-[150] p-4">
        <div class="bg-white rounded-xl max-w-2xl w-full max-h-[90vh] overflow-y-auto shadow-2xl flex flex-col md:flex-row">
            <!-- Product Image -->
            <div class="p-6 md:w-1/2 flex items-center justify-center navy-bg rounded-t-xl md:rounded-l-xl md:rounded-tr-none">
                <img id="detail-image" src="" alt="නිෂ්පාදන ඡායාරූපය" class="w-full h-auto max-h-80 object-contain rounded-lg shadow-xl border border-gray-200">
            </div>
            
            <!-- Product Details -->
            <div class="p-6 md:w-1/2 flex flex-col justify-between">
                <div>
                    <h3 id="detail-title" class="text-3xl font-extrabold text-gray-900 mb-1"></h3>
                    <p id="detail-weight" class="text-xl font-semibold gold-text mb-4"></p>
                    <p id="detail-category" class="text-sm text-gray-500 mb-4"></p>

                    <div class="mb-4 pt-4 border-t border-gray-200">
                        <p id="detail-description" class="text-gray-700 leading-relaxed"></p>
                    </div>
                </div>

                <div class="mt-6 space-y-3">
                    <p class="text-3xl font-extrabold gold-text" id="detail-price"></p>
                    <button id="detail-add-to-cart" class="w-full text-white font-bold py-3 rounded-lg transition duration-200 navy-bg hover:opacity-90">
                        කරත්තයට එක් කරන්න
                    </button>
                    <button onclick="window.gemirasaApp.closeModal()" class="w-full text-gray-700 bg-gray-200 font-bold py-3 rounded-lg hover:bg-gray-300 transition duration-200">
                        වසන්න
                    </button>
                </div>
            </div>
        </div>
    </div>

    <script type="text/javascript">
        // Helper function to get a category-specific image URL
        function getProductImage(category) {
            switch(category) {
                case 'Spices':
                    // කුළුබඩු සඳහා ඡායාරූපය
                    return 'https://placehold.co/400x400/b87333/ffffff?text=Pure+Spices';
                case 'Cashew':
                    // කජු සඳහා ඡායාරූපය
                    return 'https://placehold.co/400x400/964b00/ffffff?text=Quality+Cashews';
                case 'Soya':
                    // සෝයා සඳහා ඡායාරූපය
                    return 'https://placehold.co/400x400/6b8e23/ffffff?text=Soya+Products';
                case 'Macaroni_Noodles':
                    // මැකරෝනි සහ නූඩ්ල්ස් සඳහා ඡායාරූපය
                    return 'https://placehold.co/400x400/ff7f50/ffffff?text=Pasta+Items';
                case 'Flour_Staples':
                    // පිටි සහ අනෙකුත් අත්‍යවශ්‍ය ද්‍රව්‍ය සඳහා ඡායාරූපය
                    return 'https://placehold.co/400x400/cccccc/000000?text=Staple+Goods';
                default:
                    return 'https://placehold.co/400x400/0A1931/B87333?text=Gamirasa';
            }
        }

        // D. PRODUCT INVENTORY MOCK DATA (130 ITEMS)
        // සියලුම අයිතම 130ට 'Marked Price', ප්‍රවර්ගය, සහ විස්තරය ඇතුළත් කර ඇත.
        const productData = [
            // --- SPICES (කුළුබඩු) - 001 - 077 ---
            { id: 'p001', name: 'Chilli Powder', weight: '50g', price: 70.00, stockStatus: 'In Stock', category: 'Spices', description: 'අපේ අමු මිරිස් කුඩු 100% ක් පිරිසිදු මිරිස් වලින් සකස් කර ඇති අතර, ඔබේ කෑමට අවශ්‍ය සැර සහ වර්ණය ලබා දෙයි.' },
            { id: 'p002', name: 'Chilli Powder', weight: '100g', price: 140.00, stockStatus: 'In Stock', category: 'Spices', description: 'අපේ අමු මිරිස් කුඩු 100% ක් පිරිසිදු මිරිස් වලින් සකස් කර ඇති අතර, ඔබේ කෑමට අවශ්‍ය සැර සහ වර්ණය ලබා දෙයි.' },
            { id: 'p003', name: 'Chilli Powder', weight: '250g', price: 350.00, stockStatus: 'In Stock', category: 'Spices', description: 'අපේ අමු මිරිස් කුඩු 100% ක් පිරිසිදු මිරිස් වලින් සකස් කර ඇති අතර, ඔබේ කෑමට අවශ්‍ය සැර සහ වර්ණය ලබා දෙයි.' },
            { id: 'p004', name: 'Chilli Powder', weight: '500g', price: 525.00, stockStatus: 'Out of Stock', category: 'Spices', description: 'අපේ අමු මිරිස් කුඩු 100% ක් පිරිසිදු මිරිස් වලින් සකස් කර ඇති අතර, ඔබේ කෑමට අවශ්‍ය සැර සහ වර්ණය ලබා දෙයි.' },
            { id: 'p005', name: 'Chilli Powder No-02', weight: '1kg', price: 900.00, stockStatus: 'In Stock', category: 'Spices', description: 'වාණිජ අවශ්‍යතා සඳහා විශේෂයෙන් සකස් කරන ලද, උසස් තත්ත්වයේ මිරිස් කුඩු.' },
            { id: 'p006', name: 'Chilli Powder No-01', weight: '1kg', price: 1050.00, stockStatus: 'In Stock', category: 'Spices', description: 'වඩාත් පිරිසිදු, උසස්ම තත්ත්වයේ මිරිස් කුඩු. විශේෂඥයන්ගේ තේරීම.' },
            { id: 'p007', name: 'Chilli Pieces', weight: '50g', price: 75.00, stockStatus: 'In Stock', category: 'Spices', description: 'රළු කැබලිවලට කපාගත් මිරිස්. කෑමට ගොරෝසු සැර පෙනුමක් එක් කරයි.' },
            { id: 'p008', name: 'Chilli Pieces', weight: '100g', price: 150.00, stockStatus: 'In Stock', category: 'Spices', description: 'රළු කැබලිවලට කපාගත් මිරිස්. කෑමට ගොරෝසු සැර පෙනුමක් එක් කරයි.' },
            { id: 'p009', name: 'Chilli Pieces', weight: '250g', price: 375.00, stockStatus: 'In Stock', category: 'Spices', description: 'රළු කැබලිවලට කපාගත් මිරිස්. කෑමට ගොරෝසු සැර පෙනුමක් එක් කරයි.' },
            { id: 'p010', name: 'Chilli Pieces', weight: '500g', price: 575.00, stockStatus: 'In Stock', category: 'Spices', description: 'රළු කැබලිවලට කපාගත් මිරිස්. කෑමට ගොරෝසු සැර පෙනුමක් එක් කරයි.' },
            { id: 'p011', name: 'Chilli Pieces No-02', weight: '1kg', price: 950.00, stockStatus: 'Out of Stock', category: 'Spices', description: 'තෝරාගත් මිරිස් කැබලි. විශාල ප්‍රමාණයේ අවශ්‍යතා සඳහා.' },
            { id: 'p012', name: 'Chilli Pieces No-01', weight: '1kg', price: 1100.00, stockStatus: 'In Stock', category: 'Spices', description: 'උසස්ම තත්ත්වයේ මිරිස් කැබලි, වර්ණය හා රසය සඳහා.' },
            { id: 'p013', name: 'Roasted Chilli Powder', weight: '50g', price: 90.00, stockStatus: 'In Stock', category: 'Spices', description: 'බැදපු මිරිස් කුඩු. ගැඹුරු සුවඳක් සහ දුම් රසයක් එක් කරයි. කරිවලට වඩාත් සුදුසුයි.' },
            { id: 'p014', name: 'Roasted Chilli Powder', weight: '100g', price: 170.00, stockStatus: 'In Stock', category: 'Spices', description: 'බැදපු මිරිස් කුඩු. ගැඹුරු සුවඳක් සහ දුම් රසයක් එක් කරයි. කරිවලට වඩාත් සුදුසුයි.' },
            { id: 'p015', name: 'Roasted Chilli Powder', weight: '250g', price: 420.00, stockStatus: 'In Stock', category: 'Spices', description: 'බැදපු මිරිස් කුඩු. ගැඹුරු සුවඳක් සහ දුම් රසයක් එක් කරයි. කරිවලට වඩාත් සුදුසුයි.' },
            { id: 'p016', name: 'Roasted Chilli Powder', weight: '500g', price: 650.00, stockStatus: 'In Stock', category: 'Spices', description: 'බැදපු මිරිස් කුඩු. ගැඹුරු සුවඳක් සහ දුම් රසයක් එක් කරයි. කරිවලට වඩාත් සුදුසුයි.' },
            { id: 'p017', name: 'Roasted Chilli Powder', weight: '1kg', price: 1200.00, stockStatus: 'In Stock', category: 'Spices', description: 'බැදපු මිරිස් කුඩු. ගැඹුරු සුවඳක් සහ දුම් රසයක් එක් කරයි. කරිවලට වඩාත් සුදුසුයි.' },
            { id: 'p018', name: 'Curry Powder', weight: '50g', price: 80.00, stockStatus: 'In Stock', category: 'Spices', description: 'අමු කරි කුඩු. සියලුම එළවළු සහ මස් කරි සඳහා හොඳින් ගැලපෙන සමබර මිශ්‍රණයක්.' },
            { id: 'p019', name: 'Curry Powder', weight: '100g', price: 160.00, stockStatus: 'Out of Stock', category: 'Spices', description: 'අමු කරි කුඩු. සියලුම එළවළු සහ මස් කරි සඳහා හොඳින් ගැලපෙන සමබර මිශ්‍රණයක්.' },
            { id: 'p020', name: 'Curry Powder', weight: '250g', price: 400.00, stockStatus: 'In Stock', category: 'Spices', description: 'අමු කරි කුඩු. සියලුම එළවළු සහ මස් කරි සඳහා හොඳින් ගැලපෙන සමබර මිශ්‍රණයක්.' },
            { id: 'p021', name: 'Curry Powder', weight: '500g', price: 620.00, stockStatus: 'In Stock', category: 'Spices', description: 'අමු කරි කුඩු. සියලුම එළවළු සහ මස් කරි සඳහා හොඳින් ගැලපෙන සමබර මිශ්‍රණයක්.' },
            { id: 'p022', name: 'Roasted Curry Powder', weight: '1kg', price: 1310.00, stockStatus: 'In Stock', category: 'Spices', description: 'බැදපු කරි කුඩු. මස් සහ මාළු කරි සඳහා ගැඹුරු, පොහොසත් රසයක් සහ සුවඳක් එක් කරයි.' },
            { id: 'p023', name: 'Turmeric Powder', weight: '50g', price: 260.00, stockStatus: 'In Stock', category: 'Spices', description: 'පිරිසිදු කහ කුඩු. ප්‍රබල වර්ණයක් සහ සෞඛ්‍ය ප්‍රතිලාභ ලබා දෙයි.' },
            { id: 'p024', name: 'Turmeric Powder', weight: '25g', price: 140.00, stockStatus: 'In Stock', category: 'Spices', description: 'පිරිසිදු කහ කුඩු. ප්‍රබල වර්ණයක් සහ සෞඛ්‍ය ප්‍රතිලාභ ලබා දෙයි.' },
            { id: 'p025', name: 'Turmeric Powder', weight: '10g', price: 60.00, stockStatus: 'In Stock', category: 'Spices', description: 'පිරිසිදු කහ කුඩු. ප්‍රබල වර්ණයක් සහ සෞඛ්‍ය ප්‍රතිලාභ ලබා දෙයි.' },
            { id: 'p026', name: 'Turmeric Powder', weight: '500g', price: 890.00, stockStatus: 'In Stock', category: 'Spices', description: 'පිරිසිදු කහ කුඩු. ප්‍රබල වර්ණයක් සහ සෞඛ්‍ය ප්‍රතිලාභ ලබා දෙයි.' },
            { id: 'p027', name: 'Turmeric Powder', weight: '1kg', price: 1750.00, stockStatus: 'In Stock', category: 'Spices', description: 'පිරිසිදු කහ කුඩු. ප්‍රබල වර්ණයක් සහ සෞඛ්‍ය ප්‍රතිලාභ ලබා දෙයි.' },
            { id: 'p028', name: 'Cumin Powder', weight: '50g', price: 320.00, stockStatus: 'In Stock', category: 'Spices', description: 'සුදුරු කුඩු. කරි, මස් සහ රයිස් වැනි කෑම වර්ග සඳහා අත්‍යවශ්‍යයි.' },
            { id: 'p029', name: 'Cumin Powder', weight: '100g', price: 600.00, stockStatus: 'In Stock', category: 'Spices', description: 'සුදුරු කුඩු. කරි, මස් සහ රයිස් වැනි කෑම වර්ග සඳහා අත්‍යවශ්‍යයි.' },
            { id: 'p030', name: 'Cumin Powder', weight: '250g', price: 1450.00, stockStatus: 'In Stock', category: 'Spices', description: 'සුදුරු කුඩු. කරි, මස් සහ රයිස් වැනි කෑම වර්ග සඳහා අත්‍යවශ්‍යයි.' },
            { id: 'p031', name: 'Turmeric Powder', weight: '100g', price: 500.00, stockStatus: 'In Stock', category: 'Spices', description: 'පිරිසිදු කහ කුඩු. ප්‍රබල වර්ණයක් සහ සෞඛ්‍ය ප්‍රතිලාභ ලබා දෙයි.' },
            { id: 'p032', name: 'Pepper Powder', weight: '50g', price: 290.00, stockStatus: 'In Stock', category: 'Spices', description: 'ගම්මිරිස් කුඩු. ඕනෑම කෑමකට සැර සහ සුවඳ එක් කරයි. නැවුම් ලෙස ඇඹරූ.' },
            { id: 'p033', name: 'Pepper Powder', weight: '100g', price: 540.00, stockStatus: 'In Stock', category: 'Spices', description: 'ගම්මිරිස් කුඩු. ඕනෑම කෑමකට සැර සහ සුවඳ එක් කරයි. නැවුම් ලෙස ඇඹරූ.' },
            { id: 'p034', name: 'Pepper Powder', weight: '250g', price: 1300.00, stockStatus: 'In Stock', category: 'Spices', description: 'ගම්මිරිස් කුඩු. ඕනෑම කෑමකට සැර සහ සුවඳ එක් කරයි. නැවුම් ලෙස ඇඹරූ.' },
            { id: 'p035', name: 'Pepper Powder', weight: '1kg', price: 4500.00, stockStatus: 'In Stock', category: 'Spices', description: 'ගම්මිරිස් කුඩු. ඕනෑම කෑමකට සැර සහ සුවඳ එක් කරයි. නැවුම් ලෙස ඇඹරූ.' },
            { id: 'p036', name: 'Garlic Powder', weight: '50g', price: 450.00, stockStatus: 'In Stock', category: 'Spices', description: 'සුදුළූණු කුඩු. කරි සහ මැරිනේඩ් සඳහා සුදුළූණු වල තීව්‍ර රසය පහසුවෙන් එක් කරන්න.' },
            { id: 'p037', name: 'Garlic Powder', weight: '100g', price: 850.00, stockStatus: 'In Stock', category: 'Spices', description: 'සුදුළූණු කුඩු. කරි සහ මැරිනේඩ් සඳහා සුදුළූණු වල තීව්‍ර රසය පහසුවෙන් එක් කරන්න.' },
            { id: 'p038', name: 'Ginger Powder', weight: '50g', price: 390.00, stockStatus: 'In Stock', category: 'Spices', description: 'ඉඟුරු කුඩු. නැවුම් ඉඟුරු වලට ආදේශකයක් ලෙස හෝ බේකින් සඳහා භාවිතා කරන්න.' },
            { id: 'p039', name: 'Cinnamon Powder', weight: '100g', price: 650.00, stockStatus: 'In Stock', category: 'Spices', description: 'කුරුඳු කුඩු. බේකින්, අතුරුපස හෝ කරි සඳහා භාවිතා කළ හැකි පිරිසිදු කුරුඳු.' },
            { id: 'p040', name: 'Pepper Powder', weight: '500g', price: 1825.00, stockStatus: 'In Stock', category: 'Spices', description: 'ගම්මිරිස් කුඩු. ඕනෑම කෑමකට සැර සහ සුවඳ එක් කරයි. නැවුම් ලෙස ඇඹරූ.' },
            { id: 'p041', name: 'Corriander Powder', weight: '50g', price: 110.00, stockStatus: 'In Stock', category: 'Spices', description: 'කොත්තමල්ලි කුඩු. කරි සඳහා මූලික කුළුබඩු වර්ගයකි. ගැඹුරු, මෘදු රසයක් එක් කරයි.' },
            { id: 'p042', name: 'Corriander Powder', weight: '100g', price: 200.00, stockStatus: 'Out of Stock', category: 'Spices', description: 'කොත්තමල්ලි කුඩු. කරි සඳහා මූලික කුළුබඩු වර්ගයකි. ගැඹුරු, මෘදු රසයක් එක් කරයි.' },
            { id: 'p043', name: 'Corriander Powder', weight: '250g', price: 490.00, stockStatus: 'In Stock', category: 'Spices', description: 'කොත්තමල්ලි කුඩු. කරි සඳහා මූලික කුළුබඩු වර්ගයකි. ගැඹුරු, මෘදු රසයක් එක් කරයි.' },
            { id: 'p044', name: 'Corriander Powder', weight: '500g', price: 750.00, stockStatus: 'In Stock', category: 'Spices', description: 'කොත්තමල්ලි කුඩු. කරි සඳහා මූලික කුළුබඩු වර්ගයකි. ගැඹුරු, මෘදු රසයක් එක් කරයි.' },
            { id: 'p045', name: 'Corriander Powder', weight: '1kg', price: 1450.00, stockStatus: 'In Stock', category: 'Spices', description: 'කොත්තමල්ලි කුඩු. කරි සඳහා මූලික කුළුබඩු වර්ගයකි. ගැඹුරු, මෘදු රසයක් එක් කරයි.' },
            { id: 'p046', name: 'Corriander Seeds', weight: '50g', price: 70.00, stockStatus: 'In Stock', category: 'Spices', description: 'පිරිසිදු කොත්තමල්ලි ඇට. කරි බැදීමට හෝ අඹරා ගැනීමට සුදුසුයි.' },
            { id: 'p047', name: 'Corriander Seeds', weight: '100g', price: 130.00, stockStatus: 'In Stock', category: 'Spices', description: 'පිරිසිදු කොත්තමල්ලි ඇට. කරි බැදීමට හෝ අඹරා ගැනීමට සුදුසුයි.' },
            { id: 'p048', name: 'Corriander Seeds', weight: '250g', price: 300.00, stockStatus: 'In Stock', category: 'Spices', description: 'පිරිසිදු කොත්තමල්ලි ඇට. කරි බැදීමට හෝ අඹරා ගැනීමට සුදුසුයි.' },
            { id: 'p049', name: 'Corriander Seeds', weight: '500g', price: 480.00, stockStatus: 'In Stock', category: 'Spices', description: 'පිරිසිදු කොත්තමල්ලි ඇට. කරි බැදීමට හෝ අඹරා ගැනීමට සුදුසුයි.' },
            { id: 'p050', name: 'Corriander Seeds', weight: '1kg', price: 600.00, stockStatus: 'In Stock', category: 'Spices', description: 'පිරිසිදු කොත්තමල්ලි ඇට. කරි බැදීමට හෝ අඹරා ගැනීමට සුදුසුයි.' },
            { id: 'p051', name: 'Cumin Seeds', weight: '50g', price: 160.00, stockStatus: 'In Stock', category: 'Spices', description: 'සුදුරු ඇට. කරි වලට තීව්‍ර සුවඳක් සහ රසයක් එක් කරයි.' },
            { id: 'p052', name: 'Cumin Seeds', weight: '100g', price: 310.00, stockStatus: 'In Stock', category: 'Spices', description: 'සුදුරු ඇට. කරි වලට තීව්‍ර සුවඳක් සහ රසයක් එක් කරයි.' },
            { id: 'p053', name: 'Fennel Seeds', weight: '50g', price: 110.00, stockStatus: 'In Stock', category: 'Spices', description: 'මහදුරු ඇට. මෘදු, පැණි රසැති රසයක් ඇත. කරි සහ පාන් සඳහා සුදුසුයි.' },
            { id: 'p054', name: 'Mustard Seeds', weight: '50g', price: 80.00, stockStatus: 'In Stock', category: 'Spices', description: 'අබ ඇට. තෙම්පරාදු සඳහා අත්‍යවශ්‍යයි. සැර සහ ඇඹුල් රසයක් එක් කරයි.' },
            { id: 'p055', name: 'Cloves', weight: '5g', price: 90.00, stockStatus: 'In Stock', category: 'Spices', description: 'කරාබුනැටි. ශක්තිමත්, මිහිරි සුවඳක් ඇත. කරි, අතුරුපස සහ පානයන් සඳහා.' },
            { id: 'p056', name: 'Cloves', weight: '10g', price: 170.00, stockStatus: 'In Stock', category: 'Spices', description: 'කරාබුනැටි. ශක්තිමත්, මිහිරි සුවඳක් ඇත. කරි, අතුරුපස සහ පානයන් සඳහා.' },
            { id: 'p057', name: 'Cloves', weight: '25g', price: 380.00, stockStatus: 'In Stock', category: 'Spices', description: 'කරාබුනැටි. ශක්තිමත්, මිහිරි සුවඳක් ඇත. කරි, අතුරුපස සහ පානයන් සඳහා.' },
            { id: 'p058', name: 'Nutmeg', weight: '25g', price: 550.00, stockStatus: 'In Stock', category: 'Spices', description: 'සාදික්කා. උණුසුම්, මිහිරි රසයක් ඇත. බේකින් සහ මස් කෑම සඳහා සුදුසුයි.' },
            { id: 'p059', name: 'Mace', weight: '5g', price: 210.00, stockStatus: 'In Stock', category: 'Spices', description: 'වසාවාසි. සාදික්කා වලට සමාන සියුම් රසයක් ඇත. අතුරුපස සහ සුප් සඳහා.' },
            { id: 'p060', name: 'Saffron', weight: '0.5g', price: 1200.00, stockStatus: 'In Stock', category: 'Spices', description: 'කුංකුම. ලෝකයේ වඩාත්ම මිල අධික කුළුබඩුවකි. කෑමට රන්වන් පැහැයක් සහ අද්විතීය රසයක් ලබා දෙයි.' },
            { id: 'p061', name: 'Star Anise', weight: '10g', price: 350.00, stockStatus: 'In Stock', category: 'Spices', description: 'ස්ටාර් අනිසි. ප්‍රබල ලයිකෝරයිස් රසයක් ඇත. මස් කරි සහ ස්ටූ සඳහා.' },
            { id: 'p062', name: 'Cardamom', weight: '3g', price: 100.00, stockStatus: 'In Stock', category: 'Spices', description: 'ඒලක්කි. මිහිරි, ඇරෝමැටික කුළුබඩුවකි. බේකින් සහ තේ සඳහා අත්‍යවශ්‍යයි.' },
            { id: 'p063', name: 'Cardamom', weight: '10g', price: 320.00, stockStatus: 'In Stock', category: 'Spices', description: 'ඒලක්කි. මිහිරි, ඇරෝමැටික කුළුබඩුවකි. බේකින් සහ තේ සඳහා අත්‍යවශ්‍යයි.' },
            { id: 'p064', name: 'Cardamom', weight: '25g', price: 750.00, stockStatus: 'In Stock', category: 'Spices', description: 'ඒලක්කි. මිහිරි, ඇරෝමැටික කුළුබඩුවකි. බේකින් සහ තේ සඳහා අත්‍යවශ්‍යයි.' },
            { id: 'p065', name: 'Bay Leaves', weight: '5g', price: 60.00, stockStatus: 'In Stock', category: 'Spices', description: 'බේ කොළ. සුප් සහ කරි වලට පදනම් රසයක් එක් කරයි.' },
            { id: 'p066', name: 'Vanilla Pods', weight: '2pcs', price: 400.00, stockStatus: 'Out of Stock', category: 'Spices', description: 'වැනිලා පොඩ්. උසස් තත්ත්වයේ අතුරුපස සහ බේකින් සඳහා සත්‍ය වැනිලා සාරය.' },
            { id: 'p067', name: 'Black Pepper Corns', weight: '50g', price: 380.00, stockStatus: 'In Stock', category: 'Spices', description: 'කළු ගම්මිරිස් ඇට. අඹරා ගැනීමට සුදුසුයි. තීව්‍ර, නැවුම් රසයක් ලබා දෙයි.' },
            { id: 'p068', name: 'Black Pepper Corns', weight: '100g', price: 720.00, stockStatus: 'In Stock', category: 'Spices', description: 'කළු ගම්මිරිස් ඇට. අඹරා ගැනීමට සුදුසුයි. තීව්‍ර, නැවුම් රසයක් ලබා දෙයි.' },
            { id: 'p069', name: 'White Pepper Corns', weight: '50g', price: 450.00, stockStatus: 'In Stock', category: 'Spices', description: 'සුදු ගම්මිරිස් ඇට. මෘදු සැරක් සහිත, සුප් හෝ සුදු සෝස් සඳහා සුදුසුයි.' },
            { id: 'p070', name: 'Ginger Slices (Dried)', weight: '50g', price: 150.00, stockStatus: 'In Stock', category: 'Spices', description: 'වියළි ඉඟුරු පෙති. තේ, කරි හෝ කැඳ සඳහා භාවිතා කරන්න.' },
            { id: 'p071', name: 'Kalu Duraya (Black Cumin)', weight: '50g', price: 190.00, stockStatus: 'In Stock', category: 'Spices', description: 'කළු දුරු. කරි වලට තීව්‍ර, පස් සහිත සුවඳක් එක් කරයි.' },
            { id: 'p072', name: 'Rathu Duraya (Red Cumin)', weight: '50g', price: 170.00, stockStatus: 'In Stock', category: 'Spices', description: 'රතු දුරු (කළු දුරුවලට සමාන). කරි වලට තීව්‍ර සුවඳක් එක් කරයි.' },
            { id: 'p073', name: 'Goraka (Garcinia)', weight: '100g', price: 250.00, stockStatus: 'In Stock', category: 'Spices', description: 'ගොරකා. මාළු කරි සඳහා ඇඹුල් රසය ලබා දෙයි. නැවුම් හා පිරිසිදු ගොරකා.' },
            { id: 'p074', name: 'Cinnamon Powder', weight: '50g', price: 300.00, stockStatus: 'In Stock', category: 'Spices', description: 'කුරුඳු කුඩු. බේකින්, අතුරුපස හෝ කරි සඳහා භාවිතා කළ හැකි පිරිසිදු කුරුඳු.' },
            { id: 'p075', name: 'Cinnamon Sticks', weight: '10g', price: 80.00, stockStatus: 'In Stock', category: 'Spices', description: 'කුරුඳු කැබලි. කෑමට ස්වාභාවික මිහිරි බවක් සහ සුවඳක් එක් කරයි.' },
            { id: 'p076', name: 'Cinnamon Sticks', weight: '100g', price: 650.00, stockStatus: 'In Stock', category: 'Spices', description: 'කුරුඳු කැබලි. කෑමට ස්වාභාවික මිහිරි බවක් සහ සුවඳක් එක් කරයි.' },
            { id: 'p077', name: 'Cinnamon Sticks', weight: '20g', price: 140.00, stockStatus: 'In Stock', category: 'Spices', description: 'කුරුඳු කැබලි. කෑමට ස්වාභාවික මිහිරි බවක් සහ සුවඳක් එක් කරයි.' },

            // --- SOYA (සෝයා) - 078 - 082, 116-118 ---
            { id: 'p078', name: 'Soya Tikiri', weight: '40g', price: 50.00, stockStatus: 'In Stock', category: 'Soya', description: 'කුඩා සෝයා ටිකිරි. ඉක්මන් සහ පහසු කෑමක් සඳහා. (මස් ආදේශකයක්)' },
            { id: 'p079', name: 'Soya Chunks', weight: '80g', price: 90.00, stockStatus: 'In Stock', category: 'Soya', description: 'සෝයා චන්ක්ස්. විවිධ කරි සහ කෑම වර්ග සඳහා භාවිතා කළ හැක.' },
            { id: 'p080', name: 'Soya Mutton', weight: '40g', price: 55.00, stockStatus: 'In Stock', category: 'Soya', description: 'මස් රසයට සමාන වන සේ සකස් කළ සෝයා.' },
            { id: 'p081', name: 'Soya Prawn', weight: '80g', price: 100.00, stockStatus: 'In Stock', category: 'Soya', description: 'ඉස්සන් රසයට සමාන වන සේ සකස් කළ සෝයා.' },
            { id: 'p082', name: 'Soya Fish', weight: '40g', price: 60.00, stockStatus: 'In Stock', category: 'Soya', description: 'මාළු රසයට සමාන වන සේ සකස් කළ සෝයා.' },
            { id: 'p116', name: 'Soya Cuttlefish', weight: '40g', price: 50.00, stockStatus: 'In Stock', category: 'Soya', description: 'දැල්ලන් රසයට සමාන වන සේ සකස් කළ සෝයා.' },
            { id: 'p117', name: 'Soya Crab', weight: '40g', price: 55.00, stockStatus: 'In Stock', category: 'Soya', description: 'කකුළුවන් රසයට සමාන වන සේ සකස් කළ සෝයා.' },
            { id: 'p118', name: 'Soya Chicken', weight: '40g', price: 50.00, stockStatus: 'In Stock', category: 'Soya', description: 'කුකුළු මස් රසයට සමාන වන සේ සකස් කළ සෝයා.' },

            // --- MACARONI & NOODLES (මැකරෝනි සහ නූඩ්ල්ස්) - 083-091, 111-115 ---
            { id: 'p083', name: 'Vermicelli', weight: '150g', price: 120.00, stockStatus: 'In Stock', category: 'Macaroni_Noodles', description: 'වර්මිසෙලි. පැණි රස කෑම හෝ නූඩ්ල්ස් සඳහා සුදුසුයි.' },
            { id: 'p084', name: 'Vermicelli', weight: '250g', price: 180.00, stockStatus: 'In Stock', category: 'Macaroni_Noodles', description: 'වර්මිසෙලි. පැණි රස කෑම හෝ නූඩ්ල්ස් සඳහා සුදුසුයි.' },
            { id: 'p085', name: 'Macaroni Elbow', weight: '400g', price: 290.00, stockStatus: 'In Stock', category: 'Macaroni_Noodles', description: 'එල්බෝ මැකරෝනි. සලාද සහ භාජන සඳහා.' },
            { id: 'p086', name: 'Macaroni Tube', weight: '400g', price: 290.00, stockStatus: 'In Stock', category: 'Macaroni_Noodles', description: 'ටියුබ් මැකරෝනි. සෝස් සමඟ ආහාරයට ගැනීමට වඩාත් සුදුසුයි.' },
            { id: 'p087', name: 'Macaroni Shell', weight: '400g', price: 290.00, stockStatus: 'In Stock', category: 'Macaroni_Noodles', description: 'ෂෙල් මැකරෝනි. සෝස් ඇතුලත රඳවා ගනී.' },
            { id: 'p088', name: 'Macaroni Spiral', weight: '400g', price: 290.00, stockStatus: 'In Stock', category: 'Macaroni_Noodles', description: 'ස්පිරල් මැකරෝනි. සලාද සහ ස්ටූ සඳහා.' },
            { id: 'p089', name: 'Macaroni Bend', weight: '400g', price: 290.00, stockStatus: 'In Stock', category: 'Macaroni_Noodles', description: 'බෙන්ඩ් මැකරෝනි. සියලුම ආකාරයේ මැකරෝනි කෑම සඳහා.' },
            { id: 'p090', name: 'Noodles', weight: '250g', price: 150.00, stockStatus: 'In Stock', category: 'Macaroni_Noodles', description: 'නූඩ්ල්ස්. ඉක්මන් සහ පහසු ආහාරයක්.' },
            { id: 'p091', name: 'Noodles', weight: '400g', price: 190.00, stockStatus: 'In Stock', category: 'Macaroni_Noodles', description: 'නූඩ්ල්ස්. ඉක්මන් සහ පහසු ආහාරයක්.' },
            { id: 'p111', name: 'Bend Macaroni', weight: '400g', price: 300.00, stockStatus: 'In Stock', category: 'Macaroni_Noodles', description: 'නව බෙන්ඩ් මැකරෝනි. උසස් තත්ත්වයේ තිරිඟු වලින් සාදා ඇත.' },
            { id: 'p112', name: 'Spiral Macaroni', weight: '400g', price: 300.00, stockStatus: 'In Stock', category: 'Macaroni_Noodles', description: 'නව ස්පිරල් මැකරෝනි. උසස් තත්ත්වයේ තිරිඟු වලින් සාදා ඇත.' },
            { id: 'p113', name: 'Shell Macaroni', weight: '400g', price: 300.00, stockStatus: 'In Stock', category: 'Macaroni_Noodles', description: 'නව ෂෙල් මැකරෝනි. උසස් තත්ත්වයේ තිරිඟු වලින් සාදා ඇත.' },
            { id: 'p114', name: 'Elbow Macaroni', weight: '400g', price: 300.00, stockStatus: 'In Stock', category: 'Macaroni_Noodles', description: 'නව එල්බෝ මැකරෝනි. උසස් තත්ත්වයේ තිරිඟු වලින් සාදා ඇත.' },
            { id: 'p115', name: 'Tube Macaroni', weight: '400g', price: 300.00, stockStatus: 'In Stock', category: 'Macaroni_Noodles', description: 'නව ටියුබ් මැකරෝනි. උසස් තත්ත්වයේ තිරිඟු වලින් සාදා ඇත.' },
            
            // --- FLOUR & STAPLES (පිටි සහ අත්‍යවශ්‍ය ද්‍රව්‍ය) - 092 - 104, 119-128 ---
            { id: 'p092', name: 'Papadum (Small)', weight: '100g', price: 120.00, stockStatus: 'In Stock', category: 'Flour_Staples', description: 'කුඩා පාපඩම්. ඉක්මන් සහ සැහැල්ලු කෑමක් සඳහා.' },
            { id: 'p093', name: 'Papadum (Small)', weight: '200g', price: 230.00, stockStatus: 'In Stock', category: 'Flour_Staples', description: 'කුඩා පාපඩම්. ඉක්මන් සහ සැහැල්ලු කෑමක් සඳහා.' },
            { id: 'p094', name: 'Papadum (Large)', weight: '1kg', price: 1050.00, stockStatus: 'Out of Stock', category: 'Flour_Staples', description: 'විශාල පාපඩම් තොගයක්. භෝජන සංග්‍රහ සහ උත්සව සඳහා.' },
            { id: 'p095', name: 'Noodles', weight: '500g', price: 220.00, stockStatus: 'In Stock', category: 'Macaroni_Noodles', description: 'නූඩ්ල්ස්. ඉක්මන් සහ පහසු ආහාරයක්.' },
            { id: 'p096', name: 'Papadum Bulk', weight: '500g', price: 500.00, stockStatus: 'In Stock', category: 'Flour_Staples', description: 'තොග පාපඩම්. විශාල ඇනවුම් සඳහා.' },
            { id: 'p097', name: 'Papadum Bulk', weight: '250g', price: 280.00, stockStatus: 'In Stock', category: 'Flour_Staples', description: 'තොග පාපඩම්. විශාල ඇනවුම් සඳහා.' },
            { id: 'p098', name: 'Papadum Bulk', weight: '1kg', price: 980.00, stockStatus: 'In Stock', category: 'Flour_Staples', description: 'තොග පාපඩම්. විශාල ඇනවුම් සඳහා.' },
            { id: 'p099', name: 'String Hopper Flour White', weight: '500g', price: 180.00, stockStatus: 'In Stock', category: 'Flour_Staples', description: 'සුදු ඉඳි ආප්ප පිටි. මෘදු, සිනිඳු ඉඳි ආප්ප සඳහා.' },
            { id: 'p100', name: 'String Hopper Flour White', weight: '1kg', price: 350.00, stockStatus: 'In Stock', category: 'Flour_Staples', description: 'සුදු ඉඳි ආප්ප පිටි. මෘදු, සිනිඳු ඉඳි ආප්ප සඳහා.' },
            { id: 'p101', name: 'String Hopper Flour Red', weight: '500g', price: 190.00, stockStatus: 'In Stock', category: 'Flour_Staples', description: 'රතු ඉඳි ආප්ප පිටි. තන්තු වලින් පොහොසත් පෝෂ්‍යදායී ඉඳි ආප්ප සඳහා.' },
            { id: 'p102', name: 'String Hopper Flour Red', weight: '1kg', price: 370.00, stockStatus: 'In Stock', category: 'Flour_Staples', description: 'රතු ඉඳි ආප්ප පිටි. තන්තු වලින් පොහොසත් පෝෂ්‍යදායී ඉඳි ආප්ප සඳහා.' },
            { id: 'p103', name: 'Salt Crystal', weight: '500g', price: 150.00, stockStatus: 'In Stock', category: 'Flour_Staples', description: 'ලුණු කැට. කරි සහ එළවළු සඳහා අවශ්‍ය ප්‍රමාණයට සැර එක් කිරීමට.' },
            { id: 'p104', name: 'Salt Crystal', weight: '1kg', price: 250.00, stockStatus: 'In Stock', category: 'Flour_Staples', description: 'ලුණු කැට. කරි සහ එළවළු සඳහා අවශ්‍ය ප්‍රමාණයට සැර එක් කිරීමට.' },
            { id: 'p119', name: 'Garlic Whole', weight: '100g', price: 180.00, stockStatus: 'In Stock', category: 'Spices', description: 'නැවුම් සුදුළූණු.' },
            { id: 'p120', name: 'Ginger Whole', weight: '100g', price: 150.00, stockStatus: 'In Stock', category: 'Spices', description: 'නැවුම් ඉඟුරු.' },
            { id: 'p121', name: 'Onion Powder', weight: '50g', price: 390.00, stockStatus: 'In Stock', category: 'Spices', description: 'ලූණු කුඩු. කෑම වලට රසය හා සුවඳ එක් කිරීමට පහසුම ක්‍රමය.' },
            { id: 'p122', name: 'Chilli Paste', weight: '200g', price: 450.00, stockStatus: 'In Stock', category: 'Flour_Staples', description: 'මිරිස් පේස්ට්. ක්ෂණිකව කෑමට සැර හා රසය එක් කිරීමට.' },
            { id: 'p123', name: 'Tamarind Paste', weight: '250g', price: 320.00, stockStatus: 'In Stock', category: 'Flour_Staples', description: 'සියඹලා පේස්ට්. ඇඹුල් රසය අවශ්‍ය කෑම වර්ග සඳහා.' },
            { id: 'p124', name: 'Coconut Milk Powder', weight: '100g', price: 210.00, stockStatus: 'In Stock', category: 'Flour_Staples', description: 'පොල් කිරි කුඩු. ඉක්මන් කරි හෝ පැණිරස කෑම සඳහා.' },
            { id: 'p125', name: 'Coconut Milk Powder', weight: '400g', price: 750.00, stockStatus: 'In Stock', category: 'Flour_Staples', description: 'පොල් කිරි කුඩු. ඉක්මන් කරි හෝ පැණිරස කෑම සඳහා.' },
            { id: 'p126', name: 'Rice Flour', weight: '1kg', price: 280.00, stockStatus: 'In Stock', category: 'Flour_Staples', description: 'හාල් පිටි. රොටී, ආප්ප සහ වෙනත් කෑම වර්ග සඳහා.' },
            { id: 'p127', name: 'Wheat Flour', weight: '1kg', price: 250.00, stockStatus: 'In Stock', category: 'Flour_Staples', description: 'පාන් පිටි. පාන්, රොටී සහ බේකින් සඳහා.' },
            { id: 'p128', name: 'Semolina', weight: '500g', price: 320.00, stockStatus: 'In Stock', category: 'Flour_Staples', description: 'සෙමොලිනා. පුඩිං හෝ උප්මා වැනි කෑම සඳහා.' },
            
            // --- CASHEW (කජු) - 105 - 110, 129-130 ---
            { id: 'p105', name: 'Deviled Cashew', weight: '15g', price: 130.00, stockStatus: 'In Stock', category: 'Cashew', description: 'ඩෙවිල්ඩ් කජු. සැර, රසවත් කජු. කෙටි ආහාරයක් ලෙස සුදුසුයි.' },
            { id: 'p106', name: 'Deviled Cashew', weight: '50g', price: 480.00, stockStatus: 'In Stock', category: 'Cashew', description: 'ඩෙවිල්ඩ් කජු. සැර, රසවත් කජු. කෙටි ආහාරයක් ලෙස සුදුසුයි.' },
            { id: 'p107', name: 'Oven Cashew', weight: '15g', price: 120.00, stockStatus: 'Out of Stock', category: 'Cashew', description: 'අවන් කජු. බටර් රසැති කජු. අතුරුපස හෝ කෙටි ආහාර සඳහා.' },
            { id: 'p108', name: 'Oven Cashew', weight: '50g', price: 450.00, stockStatus: 'In Stock', category: 'Cashew', description: 'අවන් කජු. බටර් රසැති කජු. අතුරුපස හෝ කෙටි ආහාර සඳහා.' },
            { id: 'p109', name: 'Roasted Cashew', weight: '15g', price: 130.00, stockStatus: 'In Stock', category: 'Cashew', description: 'බැදපු කජු. ලුණු සමග බැදපු, සම්ප්‍රදායික කජු රසය.' },
            { id: 'p110', name: 'Roasted Cashew', weight: '50g', price: 500.00, stockStatus: 'In Stock', category: 'Cashew', description: 'බැදපු කජු. ලුණු සමග බැදපු, සම්ප්‍රදායික කජු රසය.' },
            { id: 'p129', name: 'Roasted Cashew (Premium)', weight: '100g', price: 950.00, stockStatus: 'In Stock', category: 'Cashew', description: 'උසස් තත්ත්වයේ, බැදපු කජු. ඉහළම ගුණාත්මක භාවය.' },
            { id: 'p130', name: 'Oven Cashew (Premium)', weight: '50g', price: 490.00, stockStatus: 'In Stock', category: 'Cashew', description: 'උසස් තත්ත්වයේ, අවන් කජු. ඉහළම ගුණාත්මක භාවය.' }
        ];

        // Function to render products dynamically
        function renderProducts() {
            const grid = document.getElementById('product-grid');
            if (!grid) return;
            grid.innerHTML = productData.map(product => {
                const isOutOfStock = product.stockStatus === 'Out of Stock';
                const buttonClass = isOutOfStock
                    ? 'bg-gray-500 cursor-not-allowed'
                    : 'navy-bg hover:opacity-90';

                return `
                    <div class="bg-white rounded-xl shadow-lg overflow-hidden transition-all duration-300 hover:shadow-2xl flex flex-col justify-between cursor-pointer" onclick="window.gemirasaApp.showProductDetails('${product.id}')">
                        <!-- Packaging Design -->
                        <div class="flex flex-col items-center justify-center p-4">
                            <div class="product-packet-mock">
                                <!-- ලාංඡන නිරූපණය -->
                                <img src="uploaded:Untitled design (1).jpg-fdea0915-df4d-4e3b-88c5-1084dd66352d"
                                     alt="Gamirasa Logo" class="w-10 h-10 object-contain">
                                <span class="gold-text font-bold text-sm">Gamirasa</span>
                                <span class="text-xs text-center mt-1 text-gray-700">${product.name}</span>
                            </div>
                        </div>

                        <div class="p-4 text-center">
                            <!-- Item Name & Weight -->
                            <h3 class="font-bold text-lg mb-1">${product.name}</h3>
                            <p class="text-sm text-gray-500">${product.weight} (${product.category.replace('_', ' ')})</p>

                            <!-- Marked Price -->
                            <p class="text-2xl font-extrabold my-2 gold-text">
                                LKR ${product.price.toFixed(2)}
                            </p>

                            <!-- Stock Status -->
                            <p class="text-xs font-semibold ${isOutOfStock ? 'text-red-500' : 'text-green-600'} mb-3">
                                ${product.stockStatus.toUpperCase()}
                            </p>
                            
                            <!-- Action Button to View Details -->
                            <button
                                onclick="event.stopPropagation(); window.gemirasaApp.showProductDetails('${product.id}')"
                                class="w-full bg-gray-300 text-gray-800 font-semibold py-2 rounded-lg transition duration-200 hover:bg-gray-400"
                            >
                                විස්තර බලන්න
                            </button>
                        </div>
                    </div>
                `;
            }).join('');
        }

        // Render products when the page loads
        document.addEventListener('DOMContentLoaded', renderProducts);

        // Define the global app object if not already done in the module script
        if (typeof window.gemirasaApp === 'undefined') {
            window.gemirasaApp = {
                initApp: () => {},
                showView: (v) => { /* fallback navigation */
                    document.querySelectorAll('.view-section').forEach(section => section.classList.add('hidden'));
                    document.getElementById(v).classList.remove('hidden');
                },
                showModal: (t, m) => console.log(`[Modal] ${t}: ${m}`),
                closeModal: () => {},
                addToCart: (p) => { console.log(`[Local Cart Fallback] Added ${p.name}`); },
                renderCart: () => {},
                clearCart: () => {},
                checkout: () => {},
                showProductDetails: (id) => console.log(`Showing details for ${id}`)
            };
            // Fallback: Ensure initial view is set
            window.gemirasaApp.showView('homepage');
        }

    </script>
</body>
</html>
