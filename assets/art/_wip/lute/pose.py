"""Old Tobin, lute player: hand-authored layers (palette letters, see
build.py PAL). Spans in guide coordinates (row 1 is the top fill row):
row -> [(x, letters)], '_' keeps the pixel underneath. Traced from the
L-2 sheet (generation tNe48FBv3ywoKVH4fWbg) at 44 px and redrawn by hand.
Paint order: BODY, HEAD, NECK, LUTE, ARM_*.
"""
HEAD = {
 1: [(13, "BBBBB")],
 2: [(11, "BBbbbBBB")],
 3: [(10, "hBbbBBBBBB")],
 4: [(10, "HHBBBBBhhh")],
 5: [(10, "HhAaAAAaaAB")],
 6: [(10, "ghAaAAAAAAAA")],
 7: [(10, "gAAAAAHHHHH")],
 8: [(10, "aaAAhhHHHg")],
 9: [(17, "gg")],
}
# eye open (nod, pause): pupil under the brow
EYE_OPEN = {5: [(17, "AK")]}
BODY = {
 8: [(8, "yY")],
 9: [(6, "CyYYzzzzYYY")],
 10: [(4, "vvYYYzzzYYYYYYy")],
 11: [(3, "vvvvyYYYYYYYYYyy")],
 12: [(2, "vCCCvvyyYYYYYyyc")],
 13: [(1, "CCCCcvvvvcyYYYYyccc")],
 14: [(0, "vCCCcCCCCCcyYYYyccc")],
 15: [(0, "CCPPcCCCCCccyYYcccc")],
 16: [(0, "CCppcCCCCCcccyyccc")],
 17: [(0, "CCCCcCCCCCCCccccc")],
 18: [(0, "CCCCcCCCCCCCcccc")],
 19: [(0, "CCCCcCCCCCCcccc")],
 20: [(1, "CCCCCcccccc")],
 21: [(1, "CCCCCCCCCCc")],
 22: [(2, "CCCCCCCCCc")],
 23: [(2, "CCCCCCCCCc")],
 24: [(2, "CCCCCCCCCc")],
 25: [(2, "CCCCCCCCCcrqqqqqqqqq")],
 26: [(1, "CCCCCCCCCCcrqqqqqqqqqqqqqq")],
 27: [(1, "cCCCCCCCCCcrqqqqqqqqqqqqqqqq")],
 28: [(1, "cCCCCCCCCCcRRRRRRRRRRRRRRRRRR")],
 29: [(1, "cCCCCCCCCCcRRRRRRRRRRRRRRRRRR")],
 30: [(1, "cCCPPCCCCCcRRRRRRRRRRRRRRRRRR")],
 31: [(1, "cCCppCCCCCcrRRRRRRRRRRRRRRRRr")],
 32: [(1, "cCCCCCcCCCcrrrrrrrrrrrrrRRRr")],
 33: [(0, "cCCCCCcCCCxxxxx"), (17, "rRRRr"), (24, "RRRRRr")],
 34: [(0, "cCCCCCcCCCWWWWW"), (17, "rRRRr"), (24, "RRRRRr")],
 35: [(0, "ccCCCCcCCc"), (10, "ww"), (17, "rRRRr"), (24, "RRRRRr")],
 36: [(0, "cccCCCcCcc"), (10, "ww"), (17, "rrrrr"), (24, "rrrrrr")],
 37: [(1, "cccccccc"), (10, "ww"), (16, "ffffff"), (23, "fffffff")],
 38: [(2, "Ww"), (10, "ww"), (15, "DDDDDDD"), (23, "DDDDDFFF")],
 39: [(2, "Ww"), (10, "ww"), (15, "DDDDDDD"), (23, "DDDDDDDDF")],
 40: [(1, "Ww"), (11, "ww"), (15, "ddddddd"), (23, "dddddddddd")],
 41: [(1, "Ww"), (11, "ww")],
}
# the front boot toe (tapping): pixels of BODY rows 37..40 with x >= TOE_X
TOE_X = 27
NECK = {
 7: [(26, "NeeN")],
 8: [(25, "nNeNe")],
 9: [(25, "nNNN")],
 10: [(24, "nNN")],
 11: [(24, "nN")],
 12: [(23, "nN")],
 13: [(21, "BBBA")],
 14: [(20, "aBBBA")],
 15: [(20, "aABBa")],
 16: [(21, "aAa")],
 17: [(20, "nn")],
 18: [(19, "nN")],
}
LUTE = {
 17: [(15, "MMMM")],
 18: [(13, "llMMmmmm")],
 19: [(12, "lmmmmmmmmL")],
 20: [(11, "lLLmmmmmmLLL")],
 21: [(11, "lLLLLLLLLLLL")],
 22: [(11, "lLLLLooLLLLL")],
 23: [(11, "lLLLLooLLLLl")],
 24: [(12, "lLLLLLLLLl")],
 25: [(13, "llLLLLLl")],
 26: [(14, "llllll")],
}
_UPPER = {
 11: [(5, "vvvv")],
 12: [(4, "cvvvvc")],
 13: [(4, "cCCCCCc")],
 14: [(4, "cCCCCCc")],
 15: [(4, "cCCCCCc")],
}
# strumming arm: A up (hand above the strings), M mid, D down (swept past)
ARM_A = {**_UPPER, **{
 16: [(4, "cCCCCCvvv"), (13, "BBB")],
 17: [(4, "cCCCCCCCCcBBBA")],
 18: [(4, "cCCCCCCCcAABA")],
 19: [(5, "ccCCCccc"), (13, "aa")],
 20: [(6, "cccc")],
}}
ARM_M = {**_UPPER, **{
 16: [(4, "cCCCCCc")],
 17: [(4, "cCCCCCCvv"), (13, "BB")],
 18: [(4, "cCCCCCCCCcBBBA")],
 19: [(4, "cCCCCCCCcAABA")],
 20: [(5, "ccCCCccc"), (13, "aa")],
 21: [(6, "cccc")],
}}
ARM_D = {**_UPPER, **{
 16: [(4, "cCCCCCc")],
 17: [(4, "cCCCCCc")],
 18: [(4, "cCCCCCCvv")],
 19: [(4, "cCCCCCCCcc"), (14, "BB")],
 20: [(4, "cCCCCCCCcBBBA")],
 21: [(5, "ccCCCcccAABA")],
 22: [(6, "cccc"), (13, "aaa")],
}}
# pause: the near hand leaves the strings, open palm forward (talking)
ARM_P0 = {**_UPPER, **{
 16: [(4, "cCCCCCc")],
 17: [(4, "cCCCCCc")],
 18: [(4, "cCCCCCCvvvvvvvvvvvv")],
 19: [(4, "cCCCCCCCCCCCCCCCCCCcc"), (25, "Bb")],
 20: [(5, "ccCCCCCCCCCCCCCCCccABBBB")],
 21: [(6, "ccccccccccccccc"), (23, "aaAAA")],
}}
ARM_P1 = {**_UPPER, **{
 16: [(4, "cCCCCCc")],
 17: [(4, "cCCCCCcvvvvvvvvvvvv"), (25, "b")],
 18: [(4, "cCCCCCCCCCCCCCCCCCCcc"), (24, "BBb")],
 19: [(5, "ccCCCCCCCCCCCCCCCccABBBB")],
 20: [(6, "ccccccccccccccc"), (23, "aaAAA")],
}}
