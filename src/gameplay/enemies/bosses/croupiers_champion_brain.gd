class_name CroupiersChampionBrain
extends BossBrain
## The Croupier's Champion (ai croupiers_champion, Act 3 boss). P1 Deal and
## Cut; P2 adds the Roulette Floor (visible d20 from the ai stream, 2 to 6 of
## 8 segments erupt, at least 2 safe; +1 under A Debt Called In); P3 "All In":
## tells x 0.85 (tell_mult_by_phase), never below the Core Rule 2 floors.
