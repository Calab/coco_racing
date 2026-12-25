Car sprites: car_0.txt (hard left) .. car_3.txt (straight) .. car_6.txt (hard right).
Each file is exactly 20 lines of 24 characters.
  W white   K black   R red   B blue   . transparent
Colours follow the build (RB_SWAP=1 swaps red/blue). Run ./build.sh after editing.
Crash burst: crash.txt, 16 x 12 characters, same letters.  It flashes between itself and a W/R swapped copy.
Track obstacles: rock.txt (12 x 8) and oil.txt (16 x 6), same letters; they are scaled down with distance.
Curve warning: chevron.txt (8 x 8, a right-pointing chevron); the left one is its mirror image, 3 of them in red mean a severe bend.
Roadside scenery: post.txt (4 x 24) and sign.txt (24 x 24); posts every 20 lines on alternating sides, a sign every 80.

Clouds (cloud_0.txt, cloud_1.txt): W white, . sky. Any height; the width must be
a multiple of 4. Their positions are set in the CLOUDS list in tools/gen.py.
