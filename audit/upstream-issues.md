# Billets d'alignement (`CMDS/fstpy` et `cmdw-spooki/spooki`)

Billets prêts à créer (en français simple, avec exemples concrets).

---

## 1. `CMDS/fstpy` — `drop_duplicates` oublie la colonne `ig2`

- **Fichier :** `fstpy/dataframe.py` (`drop_duplicates`, liste `columns`)
- **Problème :** La liste des colonnes vérifiées contient `ig1`, `ig3` et `ig4`, **mais oublie `ig2`**. Si deux grilles différentes ont les mêmes `ig1`, `ig3`, `ig4` et ne diffèrent que par `ig2` (par exemple deux sous-grilles `Z`/`Y`/`#` ou deux grilles polaires stéréographiques avec un `pi` différent), `drop_duplicates` considère qu'elles sont identiques et en supprime une silencieusement.
- **Correctif :** Ajouter `"ig2"` dans `columns`.
- **Commande :**
  ```bash
  glab issue create -R CMDS/fstpy \
    --title "fix(dataframe): drop_duplicates oublie la colonne ig2" \
    --description "Dans \`fstpy/dataframe.py\` (\`drop_duplicates\`), la liste \`columns\` vérifie \`ig1\`, \`ig3\` et \`ig4\`, mais oublie \`ig2\`. Deux grilles différentes qui ne diffèrent que par \`ig2\` entrent donc en collision et une des deux est supprimée silencieusement."
  ```

---

## 2. `CMDS/fstpy` — `reduce_flag_values` (`!@`) et `parse_typvar("N@")`

- **Fichiers :** `fstpy/dataframe.py:493,512` (`reduce_flag_values`) et `fstpy/std_dec.py` (`parse_typvar`)
- **Problème :**
  1. Pour reconstruire le typvar `"!@"`, `reduce_flag_values` teste `(df["masked"] & df["ensemble_extra_info"])` au lieu de `(df["masks"] & df["ensemble_extra_info"])`. Un champ masque d'ensemble (`masks=True` et `ensemble_extra_info=True`) ne produit donc pas `"!@"`, alors que `VarCom/General#36`, `#73` et `cmdw-spooki/spookipy#125` confirment la triade `P@` (masqué), `!@` (masque), `N@` (nombre de membres).
  2. `parse_typvar("N@")` met `masked=True` alors que selon la décision unanime `VarCom/General#36` (2022-05-11), `N@` signifie « nombre de membres » et **n'est pas masqué** (`masked=False, masks=False`). *(Complète `CMDS/fstpy#51` et `CMDS/fstpy#41`.)*
- **Commande :**
  ```bash
  glab issue create -R CMDS/fstpy \
    --title "fix(typvar): corriger reduce_flag_values (!@) et exclure N@ de masked" \
    --description "1. Dans \`fstpy/dataframe.py\` (\`reduce_flag_values\`), remplacer \`masked & ensemble_extra_info -> '!@'\` par \`masks & ensemble_extra_info -> '!@'\` (triade \`P@\`, \`!@\`, \`N@\` confirmée dans \`VarCom/General#36, #73\` et \`cmdw-spooki/spookipy#125\`).
2. Dans \`parse_typvar('N@')\`, retourner \`masked=False, masks=False\` (décision unanime \`VarCom/General#36\` du 2022-05-11 : \`N@\` = nombre de membres, champ non masqué)."
  ```

---

## 3. `CMDS/fstpy` — `datyp` avec valeurs manquantes (`+64`) et `get_interval` quand `ip2 == ip3`

- **Fichiers :** `fstpy/std_io.py` (`DATYP_DICT`), `fstpy/std_dec.py` (`get_interval`)
- **Problème :**
  1. `DATYP_DICT` plante avec `KeyError` dès qu'un enregistrement a le bit des valeurs manquantes (`+64`, par exemple `datyp=65` ou `datyp=192`), alors que `librmn` décode simplement `datyp % 64` pour le type de base, `(datyp & 64) != 0` pour les valeurs manquantes et `(datyp & 128) != 0` pour la compression.
  2. En *new-style* (`ip3 >= 32768`), si `ip2` et `ip3` encodent la **même heure** (ex. `ip2 = 6H` et `ip3 = 6H`), `get_interval` retourne quand même un `Interval(6H@6H)` de durée 0 h, alors que la norme RPN du 2 mai 2013 précise explicitement que deux bornes identiques ne forment **pas** un intervalle (`None`).
- **Commande :**
  ```bash
  glab issue create -R CMDS/fstpy \
    --title "fix(std_io/std_dec): supporter le bit +64 dans datyp et retourner None si ip2 == ip3 dans get_interval" \
    --description "1. \`DATYP_DICT\` lève \`KeyError\` sur les codes \`datyp\` valides contenant le bit valeurs manquantes \`+64\` (ex. 65, 192), alors que \`librmn\` décode \`datyp & 0x3f\`.
2. En new-style (\`ip3 >= 32768\`), \`get_interval\` retourne un \`Interval\` de durée 0 quand \`ip2 == ip3\`, contrairement à la décision RPN du 2 mai 2013 (bornes égales = pas un intervalle)."
  ```

---

## 4. Note pour `CMDS/fstpy#64` (intervalles *old-style* dans les fichiers WEonG)

> En scannant 66 fichiers opérationnels réels (30 650 enregistrements provenant des 33 sources utilisées pour les cubes WEonG), 100 % des `ip2`/`ip3` sont encore en *old-style* (`< 32768`). On y observe 4 cas distincts :
> - `ip2 == ip3` (ex. `BLSN` avec `ip2=48, ip3=48`) → instantané (`None`).
> - `0 < ip3 < ip2` (ex. `PR` avec `ip2=48, ip3=47`) → intervalle de temps `[47h, 48h]`.
> - `ip3 > ip2` (ex. `LI` avec `ip2=48, ip3=500`) → valeur de référence non temporelle (500 mb), pas un intervalle (`None`).
> - `ip2 > 0` et `ip3 == 0` → **deux sens différents coexistent dans les mêmes fichiers** : instantané pour `HR`, `TT`, `UU`, `VV`, `GZ` (26 909 enregistrements), mais accumulation `0h → ip2` pour `PR`, `RN`, `FR`, `SN`, `PE` (ex. `ip2=84, ip3=0` dans `gdps/g0` ou `ip2=204, ip3=0` dans `gdps/g1`).
>
> Conséquence : en *old-style*, `ip2=48, ip3=0` est ambigu si on ne regarde que l'en-tête FST — il faut consulter la nature de la variable dans OpDict (instantanée vs accumulée) pour savoir si `ip3=0` signifie « inutilisé » ou « depuis l'heure 0 ».

---

## 5. `cmdw-spooki/spooki` — Ajouter `N@` dans `ProductDefinitionSectionEnum.hpp`

- **Fichier :** `meteo_infos/ProductDefinitionSectionEnum.hpp`
- **Problème :** Comme l'a signalé François Fortin, `spooki` C++ ne connaît pas encore `N@` (`VarCom/General#36`, 2022-05-11 : nombre de membres, non masqué) dans `ProductDefinitionSectionEnum.hpp`, donc `N@` retombe sur `VARIOUS (X)` (comme `!@` avant `cmdw-spooki/spooki#286`).
- **Commande :**
  ```bash
  glab issue create -R cmdw-spooki/spooki \
    --title "Ajouter le typvar N@ (non masqué) dans ProductDefinitionSectionEnum.hpp" \
    --description "Suite à la décision unanime \`VarCom/General#36\` (2022-05-11) et à \`cmdw-spooki/spooki#286\`, ajouter \`N@\` (nombre de membres, non masqué) dans \`ProductDefinitionSectionEnum.hpp\` pour éviter qu'il ne retombe sur \`VARIOUS (X)\`."
  ```
