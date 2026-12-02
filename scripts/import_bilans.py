from pathlib import Path
import fitz,json,base64,re
R=Path(__file__).resolve().parents[1];src=fitz.open('/Users/baptistemiceli/Downloads/Diffusion protocoles/MULOT - Niveau 1 V1-1-9 ajout ft mequ.pdf')
def sec(title,body,letter=None):return dict(title=title,items=body.strip().split('\n'),letter=letter)
scene=sec('Scène · Situation · Sécurité','''Sécurité de la scène.
Scène : cinématique, environnement, typologie.
Situation du secouriste dans la scène.
Anticipation de la technique de mobilisation, d’évacuation et d’extraction (si notion de dégagement d’urgence) de la victime en lien avec le Commandant des Opérations de Secours.
Transmission du bilan jaune par l’infirmier OBLIGATOIRE en cas de protocole et de complément de bilan secouriste.
Impression générale : critique ? non critique ? renfort médical ?''')
adult=[scene,
sec('Hémorragie','Recherche et maîtrise d’hémorragie active extériorisée et/ou externe.','X'),
sec('Voies aériennes et rachis cervical','''Libération des voies aériennes supérieures et stabilisation du rachis cervical.
Rechercher la perméabilité des voies aériennes.
Rechercher présence de sang et/ou vomissure et/ou salissure et/ou suie dans la bouche ou le nez (faire ouvrir la bouche).
Rechercher un fracas facial, mandibulaire.
Rechercher présence de dysphonie, dysarthrie.
Absence d’un corps étranger dans la bouche (dents, dentiers).''','A'),
sec('Ventilation','''Contrôle et maintien de la ventilation.
Exposer le thorax.
Contrôle manuel fréquence, amplitude et rythme, symétrie, pose saturomètre.
Recherche silence auscultatoire au stéthoscope (effet ON/OFF, « ça passe ou ça ne passe pas »).
Recherche de cyanose et de sueur (hypercapnie).
Recherche d’emphysème du cou et du tronc.''','B'),
sec('Fonction cardio-circulatoire','''Contrôle de la fonction cardio/circulatoire centrale.
Aspect des téguments (marbrures, pâleur, couleur, chaleur de la peau).
Contrôle présence du pouls radial.
Si présence FAR.
TRC < 2 sec (privilégier le sternum).
Blood box si trauma (thorax, abdomen, bassin, os long, sang autour de la victime).''','C'),
sec('Statut neurologique','''Contrôle du statut neurologique et des handicaps acquis.
AVPU.
Évaluation des pupilles taille/symétrie/réactivité.
Glycémie capillaire en fonction du contexte.
Recherche des troubles sensitivo-moteurs.
Recherche de trouble de la vision, de la parole, de l’équilibre, du comportement.''','D'),
sec('Environnement et exposition','''Contrôle de l’environnement délétère et exposition des lésions cachées.
Log roll pour rechercher des lésions cachées sur la partie postérieure.
Contrôle et gestion d’une température adaptée (lutter contre hypo ou hyperthermie).''','E')]
secondary=[sec('Examen de la tête aux pieds','Examen secondaire et bilan clinique et paraclinique paramédical.'),sec('SAMPLE','''Signes et symptômes.
Allergies.
Médicaments et traitements en cours.
Passé médico-chirurgical en lien avec la pathologie, antécédents familiaux.
Last meal (dernier repas), prise de toxiques (alcool, drogues…).
Événement avant l’intervention, environnement socio-familial.'''),sec('OPQRST','''Onset : depuis quand.
Provoquée par.
Qualité.
Région.
Sévérité.
Temps.'''),sec('Suite du bilan secondaire','''Cotation score de Glasgow.
FAST.
Recherche notion d’intoxication aux fumées d’incendie.
Traumatisme crânien (plaie, fracture, hémorragie…).
Prise de médicaments, de stupéfiants et/ou d’alcool.
Notion de diabète.
Rechercher taches purpuriques résistantes à la vitropression (si adulte jeune et hyperthermie).
Notion de convulsions et/ou antécédent d’épilepsie.'''),sec('Rôle de chaque intervenant','''Le plus sachant manage le bilan primaire (ISP/CA/MSP) et passe le bilan.
Pour le Chef d’Agrès : bilan secouriste CRRA.
Pour l’infirmier : un bilan paramédical et un bilan médical pour le médecin pompier au Médecin Régulateur du SAMU.
Il effectue le bilan primaire de sauvetage (ABC).
Il fait les gestes de sauvetage associés à sa compétence.
Il est garant du temps (notion de Golden Hour et du quart d’heure de platine).
Golden Hour : doit être pris en charge en milieu spécialisé au maximum 1 h après l’évènement.
Quart d’heure de platine : doit avoir quitté le lieu de l’intervention 15 minutes après le début de la prise en charge préhospitalière.
Effectuer les gestes du plus simple au plus complexe.
L’équipier assiste le leader : anticipe les gestes à effectuer et veille à la sécurité.
L’ISP peut réaliser un ECG 12 ou 18 dérivations sur sa propre initiative en fonction des différents éléments du bilan.''')]
childscene=sec('Scène · Situation · Sécurité','''Sécurité de la scène.
Scène : cinématique, environnement, typologie, triangle d’évaluation pédiatrique.
Situation du secouriste dans la scène.
Anticipation de la technique de mobilisation, d’évacuation et d’extraction de la victime en lien avec le Commandant des Opérations de Secours.
Transmission du bilan jaune par l’infirmier OBLIGATOIRE en cas de protocole et de complément de bilan secouriste.
Impression générale : critique ? non critique ? renfort médical ?''')
tep=[sec('Triangle d’évaluation pédiatrique','''Le triangle d’évaluation pédiatrique (TEP) se distingue des 3S : il renseigne une impression clinique pouvant motiver une demande de renfort précoce ou un transport initié rapidement.
C’est le premier first-look clinique, réalisé à distance, en abordant l’enfant. Aucun paramètre n’est quantifié.
Les trois critères ABC du TEP ne sont pas les mêmes que dans l’ABCDE.
A — Apparence générale : tonicité, état de la perfusion cérébrale et statut neurologique sommaire.
B — Work of Breathing : travail respiratoire (compensé ou décompensé).
C — Coloration to skin : perfusion périphérique (altérée ou adaptée).
L’ABC du TEP en first-look a vocation de triage et peut catégoriser précocement un enfant en état critique. Une demande de renfort peut être demandée à cette étape.
Le TEP est toujours suivi d’une évaluation +/- traitement en XABCDE.'''),sec('TEP · Apparence générale — TICRL','''Tonus.
Interactivité/conscience.
Consolabilité.
Regard.
Langage (vivacité des cris, geignement, parle).
Un élément défavorable = DANGER.'''),sec('TEP · Travail respiratoire','''Son anormal : Grunting (= stridor, gémissement) ; Whezzing (= sifflement).
Position anormale : trépied, assis en détresse, etc.
Signes de lutte : tirage des muscles du cou, tirage sus-sternal, balancement thoraco-abdominal, mouvements paradoxaux.
Battement des ailes du nez.'''),sec('TEP · Coloration de la peau','''Pâleur (peau ou muqueuses).
Moiteur.
Cyanose (péribuccale notamment).
Marbrures (tronc, cuisses).''')]
child=[childscene]+tep+[adult[1],sec('Voies aériennes et rachis cervical','''Libération des voies aériennes supérieures et stabilisation du rachis cervical.
Stabilisation unique (maintien tête avec mains) en dessous de 1 an.
Position neutre du rachis < 1 an.
Billot du rachis cervical au lombaire (draps VSAV).
Penser à la désobstruction rhino-pharyngée chez le tout petit (FT 08).''','A'),sec('Ventilation','''Contrôle et maintien de la ventilation.
Exposer le thorax.
Contrôle manuel : fréquence, amplitude, rythme, symétrie, pose saturomètre.
Champs pulmonaires (base sous axillaire).
Normes hémodynamiques (FT 06).
Recherche des sollicitations des muscles accessoires.
Signes de gravité respiratoire, sueur, cyanose.
Recherche silence auscultatoire au stéthoscope (effet ON/OFF, « ça passe ou ça ne passe pas »).
Recherche d’emphysème du cou et du tronc.''','B'),sec('Fonction cardio-circulatoire','''Contrôle de la fonction cardio/circulatoire centrale.
Normes hémodynamiques sur la fiche technique (FT 06).
TRC sternal unique.
Contrôle de la couleur de peau, peau moite ?
Contrôle de la température de la peau et des extrémités.
Évaluer la souplesse de la fontanelle antérieure.
Contrôle présence du pouls radial/huméral (FC au stéthoscope si < 1 an).
Blood Box : thorax, abdomen, bassin, os long, sang autour (attention cuir chevelu).''','C'),sec('Statut neurologique','''Contrôle du statut neurologique.
AVPU.
Glycémie au talon (< 1 an) et en fonction du contexte.
Motricité et sensibilité des quatre membres.
Recherche des troubles sensitivo-moteurs.
Contrôle des pupilles.
Recherche de trouble de la vision, de la parole, de l’équilibre, du comportement.''','D'),sec('Environnement et exposition','''Contrôle de l’environnement délétère et exposition.
Prise de température centrale par les parents.
Déshabiller entièrement l’enfant, enlever la couche (en dessous de 1 an), ne pas oublier de le recouvrir.''','E')]
extras=sec('Compléments pédiatriques','''Faire chercher le carnet de santé de l’enfant avec les dernières vaccinations.
Environnement socio-familial, veiller aux possibles maltraitances.
Demander aux parents s’il y a eu une modification du comportement de l’enfant.
Rôle de chaque intervenant : cf. bilan adulte.''')
obst=[sec('Actions réflexes','Idem bilan adulte.','A'),sec('Respiration','La FR est augmentée jusqu’à 50 % en fin de grossesse.','B'),sec('Circulation','''Pouls radial perceptible, qualité de la fréquence cardiaque, pression artérielle (Diast/Syst/PAM), surveillance des signes de choc.
BloodBox ET contrôle des sous-vêtements, serviette hygiénique, surface sur laquelle la parturiente est installée.
Inspection à la vulve.
Si présence d’une tache de sang supérieure à une sous-tasse et/ou caillots nombreux = DANGER.
Tilt gauche quelle que soit la situation.''','C'),sec('Neurologique','''Surveillance neuro, motricité et sensibilité des quatre membres, désorientation temporo-spatiale ? PCI ?
Posture de la parturiente (post-convulsion, flexion et/ou extension anormales), score AVPU.''','D'),sec('Exposition et environnement','''Rechercher un signe d’hémorragie et la présence du bébé visible à la vulve.
Procidence du cordon (le cordon est à la vulve avant le bébé, URGENCE VITALE).
Rupture de la poche des eaux, aspect du liquide amniotique : aspect de purée de pois, teinté verdâtre, clair, blanchâtre.
Bombement du périnée à chaque contraction.
Évaluer la température de la pièce et la salubrité de l’environnement.''','E'),sec('Fond utérin','Si fond au-dessus de l’ombilic : grossesse au-delà de 24 SA.','F'),sec('Aller à l’essentiel','''Identification d’une situation critique :
Perte sanguine anté ou post-partum.
Procidence du cordon. NE PAS TOUCHER LE CORDON.
Suspicion d’embolie amniotique (choc hémorragique avec CIVD associé à un choc neurologique).
ACR maternel.
Dystocie des épaules.
Éclampsie, HTA.
Placenta anormalement inséré : voir dans le dossier clinique (prævia, accréta).
Décollement à suspecter si saignement anormal et/ou contracture utérine totale ou partielle sans relâchement perceptible.''','G'),sec('Examen paramédical · Administratif','''Hôpital de suivi.
Dossier de maternité.
Carte de groupe sanguin.
Dernière échographie.
Gestité et parité.
Nombre de semaines d’aménorrhée (SA).'''),sec('Prématurité','''< 28 SA : très grande prématurité.
28–32 SA : grande prématurité.
32–36 SA : moyenne prématurité.
> 36 SA : à terme.
Bornes reproduites telles qu’affichées dans le document source.'''),sec('Facteurs de risques','''Évaluation des pertes : couleurs, aspect, volume, odeur.
Saignements : aspect, caillots.'''),sec('Score de Malinas','''Parité : I = 0 ; II = 1 ; III+ = 2.
Durée du travail : < 3 h = 0 ; 3–5 h = 1 ; > 5 h = 2.
Durée des contractions : < 1 min = 0 ; 1 min = 1 ; > 1 min = 2.
Intervalle (minutes) : > 5 = 0 ; 3–5 = 1 ; < 3 = 2.
Perte des eaux : non = 0 ; < 1 h = 1 ; > 1 h = 2.
Score < 5 : marge de temps, transport possible après régulation.
Entre 5 et 7 : attention, surtout si multipare.
> 7 et/ou sensation de poussée : accouchement imminent.'''),sec('Anamnèse · Douleur · Mouvements fœtaux','''Gestion de la douleur — Qualité : apparition brutale/progressive ; type : contraction, coup de poignard, lancinante.
L’utérus est-il dur au moment de la contraction ?
Région : tête/thorax/abdomen/périnée.
Mouvements fœtaux ?''')]
damage=[sec('Introduction','Le damage control est un concept issu de la prise en charge des blessés au sein de l’armée, permettant la survie de ceux-ci par la réalisation de gestes immédiats de sauvegarde, leur extraction, leur stabilisation à minima et leur évacuation rapide vers un bloc d’intervention chirurgical.'),sec('Scène · Situation · Sécurité','Nombreuses victimes, contexte non sécuritaire de type attentat, plaies par arme à feu ou armes blanches, traumatisme avec plaies hémorragiques, traumatisme abdominal ou thoracique fermé, suspicion de fracture du bassin.'),sec('Nombreuses victimes · Hors NRBC','''S’assurer d’être en sécurité avant de s’engager.
Soustraire les victimes du danger si possible.
Trier les victimes (DCD, UA, UR, impliqués).
Effectuer les gestes d’urgences salvateurs (en priorité sur les victimes en UA) : libération des voies aériennes, contrôle des hémorragies, +/- oxygène.
Position d’attente adaptée : victime consciente avec DRA, position demi-assise ; victime consciente avec DCA, position allongée ; victime inconsciente ou avec troubles de conscience, position latérale de sécurité.
Avoir en tête l’idée d’une évacuation rapide.'''),sec('Hémorragie','''Contrôle hémorragie extériorisée et/ou externe.
Compression manuelle directe puis pansement compressif.
Si plaie non garrotable : pansement hémostatique de type Quicklot®.
Garrot tourniquet à la racine du membre en cas d’hémorragie incontrôlée.''','X'),sec('Voies aériennes','Libération des voies aériennes supérieures : stabilisation du rachis cervical.','A'),sec('Respiration','''Recherche de détresse respiratoire.
En cas de traumatisme pénétrant thoracique (balistique ou arme blanche), contrôler l’entrée et la sortie, LOGROLL ici.
Rechercher les signes d’un pneumothorax compressif si contexte évocateur.
Signes de gravité : entonnoir xiphoïdien ; balancement thoraco-abdominal ; tirage/mise en jeu des muscles accessoires ; volet costal avec respiration asynchrone.
Rechercher une cyanose.
Rechercher une asymétrie thoracique.
Rechercher la présence d’emphysème.
O2 en inhalation pour 94 % < SpO2 ≤ 98 %.
Occlure la plaie thoracique par un pansement trois côtés si plaie soufflante (penser à obturer la plaie dorsale).''','B'),sec('Circulation','''Rechercher pâleur, sensation de soif, marbrures.
Évaluation de l’humidité/moiteur de la peau.
Position allongée.
Mise en place de la ceinture trochantérienne : si patient conscient avec contexte évocateur (SSS) et signes de choc ; si patient conscient avec douleur importante au bassin ; si patient inconscient avec contexte évocateur et signe de choc.''','C'),sec('Neurologique','Cotation AVPU (Alert/Verbal/Pain response/Unresponsive).','D'),sec('Exposition','''Log roll.
Rechercher dans le E toutes les lésions cachées mettant en jeu le pronostic vital non vues dans l’X-ABCDE (examen des zones couvertes : fracture de cheville ouverte dans la botte du motard par exemple).
Lutter contre l’hypothermie.''','E'),sec('Évacuation rapide','Bilan secondaire : si possible pendant le transport.')]
bilans=[]
for id,title,pages,sections,pop,kind in [('primaire-adulte','Bilan primaire',[8],adult,'adult','primaire'),('secondaire-adulte','Bilan secondaire',[9],secondary,'adult','secondaire'),('primaire-enfant','Bilan primaire',[10,11],child,'child','primaire'),('secondaire-enfant','Bilan secondaire',[11,9],[sec('Référence adulte','Le document renvoie à l’examen adulte. Les rubriques adultes ci-dessous sont reprises en complément des éléments pédiatriques.'),extras]+secondary,'child','secondaire'),('obstetrical','Bilan obstétrical',[12,13],obst,None,None),('damage-control','Bilan damage control',[14,15],damage,None,None)]:
 doc=fitz.open()
 for n in pages:doc.insert_pdf(src,from_page=n-1,to_page=n-1)
 raw=doc.tobytes(garbage=4,deflate=True)
 folder=R/'output/maquettes/bilans';folder.mkdir(exist_ok=True);(folder/(id+'.pdf')).write_bytes(raw)
 for i,n in enumerate(pages):assert doc[i].get_text()==src[n-1].get_text()
 bilans.append(dict(id=id,title=title,pages=pages,sections=sections,population=pop,kind=kind,pdf=base64.b64encode(raw).decode(),alert='Si le patient se dégrade, reprendre l’approche du début.' if kind else ''))
(R/'output/maquettes/bilans-index.json').write_text(json.dumps([{k:v for k,v in b.items() if k!='pdf'} for b in bilans],ensure_ascii=False,indent=2))
p=R/'output/maquettes/pisu-prototype.html';s=p.read_text()
line='const bilanCatalog='+json.dumps(bilans,ensure_ascii=False)+';'
if 'const bilanCatalog=' in s:
 s=re.sub(r'const bilanCatalog=[^\n]*',lambda m:line,s)
else:
 s=s.replace('initializeCatalog();dashboard();renderProtocol();renderTool();',line+'\ninitializeCatalog();initializeBilans();dashboard();renderProtocol();renderTool();')
p.write_text(s)
print('6 bilans structurés ; PDF originaux et contenus texte intégrés.')
