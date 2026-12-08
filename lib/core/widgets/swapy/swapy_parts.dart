import 'dart:ui' show Size;

/// Vector layers of Swapy's "Celebrate" pose, exported from the Figma frame
/// "Swapy Rig / Celebrate" (page HI-FI Mobile).
///
/// Every layer shares the same 400×440 canvas, so the layers stack directly
/// and every pivot in `SwapyCelebration` is expressed in that space.
abstract final class SwapyParts {
  static const canvas = Size(400, 440);

  static const shadow = r'''<svg width="400" height="440" viewBox="0 0 400 440" fill="none" xmlns="http://www.w3.org/2000/svg">
<path opacity="0.3" d="M206 405C245.212 405 277 399.404 277 392.5C277 385.596 245.212 380 206 380C166.788 380 135 385.596 135 392.5C135 399.404 166.788 405 206 405Z" fill="#F2C6C9" fill-opacity="0.9"/>
</svg>''';

  static const armLeft = r'''<svg width="400" height="440" viewBox="0 0 400 440" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M130 274C105.333 261.333 89.3333 243 82 219" stroke-width="25" stroke-linecap="round" stroke-linejoin="round" stroke="#F2C6C9"/>
<path d="M80 229C88.2843 229 95 220.941 95 211C95 201.059 88.2843 193 80 193C71.7157 193 65 201.059 65 211C65 220.941 71.7157 229 80 229Z" fill="#F2C6C9"/>
</svg>''';

  static const armRight = r'''<svg width="400" height="440" viewBox="0 0 400 440" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M283 273C307 259.667 321.667 239.667 327 213" stroke-width="25" stroke-linecap="round" stroke-linejoin="round" stroke="#F2C6C9"/>
<path d="M329 222C337.284 222 344 213.941 344 204C344 194.059 337.284 186 329 186C320.716 186 314 194.059 314 204C314 213.941 320.716 222 329 222Z" fill="#F2C6C9"/>
</svg>''';

  static const tail = r'''<svg width="400" height="440" viewBox="0 0 400 440" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M275.511 318.585C298.177 316.473 302.896 332.989 306.042 340.893C311.911 355.639 276.751 350.808 264.357 340.893" stroke-width="5.577" stroke-linecap="round" stroke="#73141D"/>
</svg>''';

  static const body = r'''<svg width="400" height="440" viewBox="0 0 400 440" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M206.156 369.955C253.384 369.955 291.67 328.34 291.67 277.005C291.67 225.67 253.384 184.055 206.156 184.055C158.928 184.055 120.642 225.67 120.642 277.005C120.642 328.34 158.928 369.955 206.156 369.955Z" fill="#F2C6C9"/>
<path d="M206.157 355.083C232.851 355.083 254.491 328.449 254.491 295.595C254.491 262.741 232.851 236.107 206.157 236.107C179.463 236.107 157.823 262.741 157.823 295.595C157.823 328.449 179.463 355.083 206.157 355.083Z" fill="#FBF4F5"/>
</svg>''';

  /// Head without eyes: ears, face, muzzle, nose, mouth and cheeks.
  static const head = r'''<svg width="400" height="440" viewBox="0 0 400 440" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M160.972 167.789C174.856 164.069 181.372 143.366 175.526 121.548C169.68 99.7308 153.685 85.0599 139.801 88.7801C125.917 92.5003 119.401 113.203 125.247 135.021C131.093 156.838 147.088 171.509 160.972 167.789Z" fill="#73141D"/>
<path d="M157.122 157.142C165.056 155.016 168.472 142.038 164.752 128.154C161.031 114.27 151.584 104.738 143.65 106.863C135.717 108.989 132.301 121.968 136.021 135.852C139.741 149.736 149.189 159.268 157.122 157.142Z" fill="#F2C6C9"/>
<path d="M251.341 167.789C265.225 171.509 281.219 156.838 287.065 135.02C292.911 113.203 286.395 92.5002 272.511 88.78C258.627 85.0598 242.633 99.7307 236.787 121.548C230.941 143.366 237.457 164.069 251.341 167.789Z" fill="#73141D"/>
<path d="M255.191 157.142C263.124 159.268 272.572 149.736 276.292 135.852C280.012 121.968 276.596 108.989 268.663 106.863C260.729 104.737 251.282 114.269 247.561 128.153C243.841 142.037 247.257 155.016 255.191 157.142Z" fill="#F2C6C9"/>
<path d="M206.156 265.85C251.331 265.85 287.952 230.894 287.952 187.772C287.952 144.651 251.331 109.694 206.156 109.694C160.982 109.694 124.36 144.651 124.36 187.772C124.36 230.894 160.982 265.85 206.156 265.85Z" fill="#F2C6C9"/>
<path d="M206.156 250.979C234.904 250.979 258.208 231.003 258.208 206.363C258.208 181.722 234.904 161.747 206.156 161.747C177.409 161.747 154.104 181.722 154.104 206.363C154.104 231.003 177.409 250.979 206.156 250.979Z" fill="#FBF4F5"/>
<path d="M206.156 213.799C212.317 213.799 217.31 210.469 217.31 206.363C217.31 202.256 212.317 198.927 206.156 198.927C199.996 198.927 195.002 202.256 195.002 206.363C195.002 210.469 199.996 213.799 206.156 213.799Z" fill="#73141D"/>
<path d="M187.566 219.375C199.959 230.529 212.353 230.529 224.746 219.375" stroke-width="4.6475" stroke-linecap="round" stroke="#73141D"/>
<path opacity="0.5" d="M163.399 221.234C171.613 221.234 178.271 214.576 178.271 206.362C178.271 198.149 171.613 191.49 163.399 191.49C155.186 191.49 148.527 198.149 148.527 206.362C148.527 214.576 155.186 221.234 163.399 221.234Z" fill="#EA999E"/>
<path opacity="0.5" d="M248.913 221.234C257.127 221.234 263.785 214.576 263.785 206.362C263.785 198.149 257.127 191.49 248.913 191.49C240.699 191.49 234.041 198.149 234.041 206.362C234.041 214.576 240.699 221.234 248.913 221.234Z" fill="#EA999E"/>
</svg>''';

  static const eyesHappy = r'''<svg width="400" height="440" viewBox="0 0 400 440" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M164 183C172 171.667 180.333 171.667 189 183M224 183C232 171.667 240.333 171.667 249 183" stroke-width="5" stroke-linecap="round" stroke-linejoin="round" stroke="#73141D"/>
</svg>''';

  /// Swapy's own open eyes (as in the sign-in artwork), scaled to this head.
  static const eyesOpen = r'''<svg width="400" height="440" viewBox="0 0 400 440" fill="none" xmlns="http://www.w3.org/2000/svg">
<circle cx="176.412" cy="180.337" r="14.872" fill="#2B2525"/>
<circle cx="181.99" cy="174.76" r="5.577" fill="white"/>
<circle cx="176.412" cy="180.337" r="7.437" fill="#2B2525"/>
<circle cx="180.131" cy="176.619" r="2.789" fill="white"/>
<circle cx="235.9" cy="180.337" r="14.872" fill="#2B2525"/>
<circle cx="241.478" cy="174.76" r="5.577" fill="white"/>
<circle cx="235.9" cy="180.337" r="7.437" fill="#2B2525"/>
<circle cx="239.617" cy="176.619" r="2.789" fill="white"/>
</svg>''';

  /// Vertical centre of [eyesOpen]; blinking squashes the eyes around it.
  static const eyeCenterY = 180.337;

  /// Scarf band without the hanging tail.
  static const scarfBand = r'''<svg width="400" height="440" viewBox="0 0 400 440" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M135.514 239.825C182.609 249.739 229.703 249.739 276.798 239.825" stroke-width="18.59" stroke-linecap="round" stroke="#73141D"/>
<path d="M135.514 239.825C182.609 247.261 229.703 247.261 276.798 239.825" stroke-width="11.154" stroke-linecap="round" stroke="#DE535E"/>
</svg>''';

  static const scarfTail = r'''<svg width="400" height="440" viewBox="0 0 400 440" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M142.95 245.402C135.514 259.034 134.275 270.808 139.232 280.723C144.19 285.68 149.147 284.441 154.104 277.005" stroke-width="16.731" stroke-linecap="round" stroke="#73141D"/>
<path d="M142.95 245.402C135.514 257.795 134.275 268.949 139.232 278.864" stroke-width="9.295" stroke-linecap="round" stroke="#DE535E"/>
</svg>''';

  static const partyHat = r'''<svg width="400" height="440" viewBox="0 0 400 440" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M177 118L203 55L233 118H177Z" fill="#9E9766"/>
<path d="M186 96H222L228 108H181L186 96Z" fill="#FBF4F5"/>
<path d="M203 62C207.971 62 212 57.9706 212 53C212 48.0294 207.971 44 203 44C198.029 44 194 48.0294 194 53C194 57.9706 198.029 62 203 62Z" fill="#DE535E"/>
</svg>''';

  static const starLeft = r'''<svg width="400" height="440" viewBox="0 0 400 440" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M82.9999 110.2L86.9999 119L96.5999 119.8L89.3999 126.2L90.9999 135.8L82.9999 131L74.9999 135.8L76.5999 126.2L69.3999 119.8L78.9999 119L82.9999 110.2Z" fill="#DE535E"/>
</svg>''';

  static const starRight = r'''<svg width="400" height="440" viewBox="0 0 400 440" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M326 93.6001L330.5 103.5L341.3 104.4L333.2 111.6L335 122.4L326 117L317 122.4L318.8 111.6L310.7 104.4L321.5 103.5L326 93.6001Z" fill="#9E9766"/>
</svg>''';

  static const burstLines = r'''<svg width="400" height="440" viewBox="0 0 400 440" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M82 158L74 171M318 159L330 170M118 84L124 95" stroke-width="5" stroke-linecap="round" stroke-linejoin="round" stroke="#EA999E"/>
</svg>''';
}
