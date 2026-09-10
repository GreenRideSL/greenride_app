# Welcome image provenance

These assets were generated with the built-in `image_gen` tool from the user's
welcome-screen reference, then copied into this workspace. They are visual
recreations, not extracted original artwork. No CLI/API fallback was used.

Saved project assets:

- `assets/images/welcome_background.png`
- `assets/images/greenride_logo.png`

The screen's card, text, circular frame, and button are Flutter widgets; they
are not baked into the background image.

## Background prompt

Use case: photorealistic-natural. Asset type: full-bleed photographic background for the GreenRide Android welcome screen. The attached screenshot is a composition reference ONLY. Generate only the underlying photograph, without ANY UI, card, logo, text, button, phone frame, status icons, rounded corners or black overlay. Tall portrait aspect ratio approximately 9:19.5. Recreate the reference scene: lush sunny green trees and dense park foliage fill the top two thirds, blue-gray sky visible upper left, a paved gray cycling path with white lane marks curves across the lower third from bottom left toward the middle right, patches of grass and curb at bottom. A casually dressed cyclist and dark bicycle partly cropped at far left, around lower-middle of frame, with another partial bicycle wheel lower left; center kept open for overlaid logo card. Natural summer daylight, realistic photography, slightly soft focus as in the reference. Match camera composition and greenery as closely as possible. No additional objects or branding.

## Logo prompt

Use case: logo-brand. Asset type: GreenRide circular brand logo for an Android welcome card. Reference: the logo inside the user-attached welcome-screen phone screenshot; any separate park photograph is not a logo reference. Recreate that logo closely as a clean high-resolution square image: plain off-white background #F6FBF4 filling the square, generous blank padding outside the centered mark. At upper center a bold stylized capital G in forest green and emerald green, a pair of green leaves sprouting from the top-right of the G, a small elegant green bicycle and rider symbol integrated into the lower opening of the G. Below the symbol a bold rounded sans-serif wordmark with EXACT text "GreenRide": Green in very dark teal and Ride in bright leaf green. A fine green line below the wordmark with very tiny spaced uppercase tagline "RIDE GREEN. TRACK YOUR IMPACT." Keep the combined logo and wordmark within the central 78% width and 64% height, centered in the square. Flat crisp vector-like finish. No photograph, no shadows, no mockup, no phone frame, no welcome text, no button, no outer circular border; Flutter will draw the circular border. Match the reference mark rather than adding new elements.

