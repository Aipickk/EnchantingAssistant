# Enchanting Assistant

**For World of Warcraft: Forever.** A small window that shows your next Enchanting step from 1 to 300, the dust, essences, shards and rods you need for the rest of the climb, and all 215 Enchanting recipes of WoW Forever with their materials and where to get each formula.

## Features

- Detects your Enchanting skill and shows the current step of the route: the enchant or item to make, about how many are left, where to learn the recipe, the rod it needs (and whether it is in your bags) and the materials you need, with how many you already have.
- Says where to get each material: the level of the items to disenchant for each dust, essence and shard, Enchanting supplies vendors for rods, Star Wood and vials, Blacksmiths for the rods to runify, Mining, Herbalism, elementals and more.
- Reminds you to train the next rank when you reach it, with the Enchanting trainers of your faction who teach it. In WoW Forever, Journeyman and Expert Enchanters teach Apprentice and Journeyman, Artisan Enchanters (Kitta Firewind in Elwynn Forest, Hgarth in Stonetalon Mountains) teach Expert, and Annora teaches Artisan to both factions inside Uldaman, once the scorpions around her are cleared.
- **To craft and use yourself**: on the step page, up to 3 items to craft for your level and class, one per slot: wands for Mages, Priests and Warlocks, staves and off-hand items for spellcasters, idols for Druids, librams for Paladins, totems for Shamans and trinkets for everyone, with where to get the formula. Items you already have, or slots where you already use something as good, are left out; known recipes and recipes that still give skill points come first.
- **Shopping tab**: everything you still need from your skill to 300, with what you already have in your bags (and your bank once opened). The Mote of Magic the route uses are counted as Strange Dust to turn into motes. A button hides what is ready.
- **Auction House prices**: each missing material shows what it costs at the Auction House, with the total for the current step and for the whole shopping list. Prices come from your own Auction House searches, from Gold Rush when it is installed (full scans), or from Auctionator or TSM. The tooltip shows the price of one unit, where it comes from and how old it is. Materials sold by a merchant are left out. Can be turned off in the settings.
- **Recipes tab**: all 215 Enchanting recipes, with the skill they need, their materials and where to get each formula: trainer; vendor with faction and zone; monster with zone and level; quest with zone and level; container. Recipes you know are shown in green, and a button hides them.
- The 40 formulas sold for Merchant's Favor at the camps of the Azeroth Commerce Authority (Alynsia, Alliance) and Durotar Supply and Logistics (Beneris, Horde) show their Favor cost, the reputation they need and how to earn Merchant's Favor. Formulas that need a reputation show the faction and the standing.
- Opens next to the profession window when you open Enchanting, and closes when you switch to another profession or close it. Once you have moved the window, it always reopens where you left it. You can turn this off in the settings.
- Item, recipe and zone names come from the game, so they appear in your client's language. The interface is in English and French.
- **Camp tab**: the camp objects of the profession (Enchanted Lute (trainer, skill 20), Arcane Salvager (blueprint from the Shade of the Archmage or Charlga Razorflank, skill 140) and Arcane Forge (blueprint from Nanaya, skill 300; its Maker's Spark also drops from Nanaya)), whether you know each one, and its materials. Below, every reputation your recipes ask for: your standing, how much you still need, and how to gain it (repeatable turn-ins with the items and how many, quests and zones). Recipes sold against a reputation also show how much you still need.

## Commands

- `/ench`, `/enchanting` or `/enchantement`: show or hide the window
- `/ench list` or `/ench courses`: open the shopping tab
- `/ench recipes` or `/ench recettes`: open the recipes tab
- `/ench reset`: move the window back to its default position
- `/ench minimap` or `/ench minicarte`: show or hide the minimap button
- `/ench news`: what's new in the latest version (this window also opens once after each update)
- `/ench help` or `/ench aide`: list the commands

## Minimap button and settings

- A button sits around the minimap: left click opens or closes the window, right click opens the settings, and you can drag it around the minimap.
- Enchanting Assistant has its own page in the game menu: Options > AddOns > Enchanting Assistant. It has a checkbox for the minimap button and one for opening the window automatically.

## Notes

- The bank is only counted after you have opened it once in the session.
- Enchants go on an item: the route uses your own gear, or cheap items of the right slot from a vendor.
- The route follows Wowhead's Enchanting leveling guide for WoW Forever ("Tried & Tested in Forever", updated 3 November 2026). Its formulas come from Dalria (Ashenvale) or Kulwia (Stonetalon Mountains), Lokhtos Darkbargainer (Blackrock Depths) or Kania (Silithus), Mythrin'dir (Darnassus) or Daniel Bartlett (Undercity), and Lorelae Wintersong (Moonglade). Each enchant shows the rod named in its Wowhead tooltip.
- Recipes, materials and where to get each formula come from Wowhead's WoW Forever database (1 December 2026). The trainers come from Wowhead's Enchanting Overview for WoW Forever.
- Some recipes are in Wowhead's database but have no source in WoW Forever yet (for example Torch of Light, Steadfast Libram, Idol of Swiftness, Enchant Shield - Critical Strike, Enchant Off-Hand - Superior Intellect): they are left out until Wowhead lists where to get them.

## License

MIT. Made by Aipickk.

## Names in French

On a French client, the names of vendors, trainers, monsters, quests and containers are shown in French. They come from Wowhead's French WoW Forever pages and from the French World of Warcraft Classic database of pfQuest (github.com/shagu/pfQuest, MIT license).

## Fonts

The window uses Cormorant SC and Quattrocento Sans, under the SIL Open Font License (license files in Media/Fonts).

---

# Assistant Enchantement

**Pour World of Warcraft: Forever.** Une petite fenêtre qui affiche ta prochaine étape d'Enchantement de 1 à 300, les poussières, essences, éclats et bâtonnets nécessaires pour la suite, et les 215 recettes d'Enchantement de WoW Forever avec leurs composants et où trouver chaque formule.

## Fonctions

- Détecte ta compétence d'Enchantement et affiche l'étape actuelle de la route : l'enchantement ou l'objet à faire, à peu près combien il en reste, où apprendre la recette, le bâtonnet qu'elle demande (et s'il est dans tes sacs) et les composants nécessaires, avec combien tu en as déjà.
- Dit où trouver chaque composant : le niveau des objets à désenchanter pour chaque poussière, essence et éclat, les marchands de fournitures d'enchantement pour les bâtonnets, le Bois d'étoile et les fioles, les forgerons pour les bâtonnets à rendre runiques, le Minage, l'Herboristerie, les élémentaires et plus encore.
- Te rappelle d'apprendre le rang suivant au bon moment, avec les maîtres enchanteurs de ta faction qui l'enseignent. Dans WoW Forever, les enchanteurs Compagnon et Expert enseignent Apprenti et Compagnon, les enchanteurs Artisan (Kitta Firewind dans la forêt d'Elwynn, Hgarth dans les Serres-Rocheuses) enseignent Expert, et Annora enseigne Artisan aux deux factions dans Uldaman, une fois les scorpions autour d'elle éliminés.
- **À fabriquer pour t'équiper** : sur la page de l'étape, jusqu'à 3 objets à fabriquer pour ton niveau et ta classe, un par emplacement : baguettes pour les Mages, Prêtres et Démonistes, bâtons et objets tenus en main gauche pour les lanceurs de sorts, idoles pour les Druides, librams pour les Paladins, totems pour les Chamans et bijoux pour tous, avec où trouver la formule. Les objets que tu as déjà, ou les emplacements où tu utilises déjà aussi bien, sont écartés ; les recettes connues et celles qui donnent encore des points passent en premier.
- **Onglet Courses** : tout ce qu'il te faut encore de ta compétence jusqu'à 300, avec ce que tu as déjà dans tes sacs (et ta banque une fois ouverte). Les éclats de magie utilisés par la route sont comptés en Poussière étrange à transformer. Un bouton masque ce qui est prêt.
- **Prix à l'hôtel des ventes** : chaque composant qui manque affiche son prix à l'hôtel des ventes, avec le total pour l'étape en cours et pour toute la liste de courses. Les prix viennent de tes propres recherches à l'hôtel des ventes, de Gold Rush s'il est installé (relevés complets), ou d'Auctionator ou TSM. L'infobulle montre le prix d'une unité, d'où il vient et de quand il date. Les composants vendus par un marchand sont laissés de côté. Se désactive dans les réglages.
- **Onglet Recettes** : les 215 recettes d'Enchantement, avec la compétence demandée, leurs composants et où trouver chaque formule : maître ; vendeur avec sa faction et sa zone ; monstre avec sa zone et son niveau ; quête avec sa zone et son niveau ; conteneur. Les recettes connues sont en vert, et un bouton les masque.
- Les 40 formules vendues contre de la Faveur marchande aux camps de l'Administration commerciale d'Azeroth (Alynsia, Alliance) et des Transports logistiques Durotar (Beneris, Horde) affichent leur coût en Faveur, la réputation demandée et comment gagner de la Faveur marchande. Les formules qui demandent une réputation affichent la faction et le niveau demandé.
- S'ouvre à côté de la fenêtre de métier quand tu ouvres l'Enchantement, et se ferme quand tu passes à un autre métier ou que tu la fermes. Une fois que tu as déplacé la fenêtre, elle se rouvre toujours là où tu l'as laissée. Tu peux le désactiver dans les réglages.
- Les noms des objets, des recettes et des zones viennent du jeu, dans la langue de ton client. L'interface est en français et en anglais.
- **Onglet Camp** : les objets de camp du métier (Luth enchanté (maître, compétence 20), Récupérateur arcanique (plan sur l'Ombre de l'archimage ou Charlga Trancheflanc, compétence 140) et Forge arcanique (plan sur Nanaya, compétence 300 ; son Étincelle d'invention tombe aussi sur Nanaya)), si tu connais chacun, et ses composants. En dessous, chaque réputation que demandent tes recettes : où tu en es, combien il te manque et comment la gagner (objets à rendre en boucle et combien, quêtes et zones). Les recettes vendues contre une réputation indiquent aussi combien il te manque.

## Commandes

- `/enchantement`, `/ench` ou `/enchanting` : afficher ou cacher la fenêtre
- `/ench courses` ou `/ench list` : ouvrir l'onglet Courses
- `/ench recettes` ou `/ench recipes` : ouvrir l'onglet Recettes
- `/ench reset` : replacer la fenêtre à sa position de départ
- `/ench minicarte` ou `/ench minimap` : afficher ou cacher le bouton de la minicarte
- `/ench nouveautes` : les nouveautés de la dernière version (cette fenêtre s'ouvre aussi une fois après chaque mise à jour)
- `/ench aide` ou `/ench help` : lister les commandes

## Bouton de la minicarte et réglages

- Un bouton se trouve autour de la minicarte : clic gauche pour ouvrir ou fermer la fenêtre, clic droit pour les réglages, et tu peux le faire glisser autour de la minicarte.
- Assistant Enchantement a sa page dans le menu du jeu : Options > AddOns > Assistant Enchantement. Elle contient une case pour le bouton de la minicarte et une pour l'ouverture automatique.

## Remarques

- La banque n'est comptée qu'après l'avoir ouverte une fois dans la session.
- Un enchantement se pose sur un objet : la route utilise ton équipement, ou des objets bon marché du bon emplacement achetés chez un marchand.
- La route suit le guide de l'Enchantement de Wowhead pour WoW Forever (« Tried & Tested in Forever », mis à jour le 3 novembre 2026). Ses formules viennent de Dalria (Orneval) ou Kulwia (Serres-Rocheuses), Lokhtos Darkbargainer (Profondeurs de Rochenoire) ou Kania (Silithus), Mythrin'dir (Darnassus) ou Daniel Bartlett (Fossoyeuse), et Lorelae Wintersong (Reflet-de-Lune). Chaque enchantement affiche le bâtonnet indiqué dans son infobulle Wowhead.
- Les recettes, les composants et où trouver chaque formule viennent de la base WoW Forever de Wowhead (1er décembre 2026). Les maîtres viennent de la présentation de l'Enchantement de Wowhead pour WoW Forever.
- Certaines recettes sont dans la base de Wowhead mais n'ont pas encore de source dans WoW Forever (par exemple Torch of Light, Steadfast Libram, Idol of Swiftness, Enchant Shield - Critical Strike, Enchant Off-Hand - Superior Intellect ; noms anglais) : elles sont laissées de côté jusqu'à ce que Wowhead dise où les trouver.

## Licence

MIT. Fait par Aipickk.

## Noms en français

Sur un client français, les noms des vendeurs, des maîtres, des monstres, des quêtes et des conteneurs sont en français. Ils viennent des pages françaises WoW Forever de Wowhead et de la base française de World of Warcraft Classic de pfQuest (github.com/shagu/pfQuest, licence MIT).

## Polices

La fenêtre utilise Cormorant SC et Quattrocento Sans, sous licence SIL Open Font License (fichiers de licence dans Media/Fonts).
