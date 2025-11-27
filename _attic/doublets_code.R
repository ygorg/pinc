####################  Usages informels du français inclusif : étude des doublets abrégés et complets sur Twitter, Reddit et YouTube ####################  

###### Les données ######
# les jeux de données
x <- read.csv("doublets_data.csv") # le fichier avec les doublets

meta <- read.csv("doublets_meta.csv") # le fichier avec les métadonnées sur les internautes


###### Statistiques descriptives et tests (section 4.1 de l'article) ######
library(data.table)
## calcul de la fréquence brute et relative des doublets, par personne
x$keyword <- 1
freq <-  tapply(x$keyword, x$id, sum)
freq <- as.data.frame(freq)
setDT(freq, keep.rownames = "id")
freq <- as.data.frame(freq)
freq <- merge(meta, freq, by ="id", all.x = T)
freq[is.na(freq)] <- 0
freq$rel_freq <- round(freq$freq*10000/freq$n_tokens, 2) # fréquence relative par personne


## nombre d'utilisateur·ices uniques
# utilisateur·ices uniques sur youtube
youtube <- subset(freq, site=="youtube")
length(which(youtube$freq>0)) # 
round(length(which(youtube$freq>0))*100/303013, 2)

# utilisateur·ices uniques sur twitter
# femmes
twitter <- subset(freq, site=="twitter")
length(which(twitter$freq>0&twitter$gender=="f")) # 
round(length(which(twitter$freq>0&twitter$gender=="f"))*100/35666 , 2)
# hommes
length(which(twitter$freq>0&twitter$gender=="h")) # 
round(length(which(twitter$freq>0&twitter$gender=="h"))*100/74467 , 2)
# non binaires
length(which(twitter$freq>0&twitter$gender=="nb")) # 
round(length(which(twitter$freq>0&twitter$gender=="nb"))*100/798 , 2)

# utilisateur·ices uniques sur reddit
# femmes
reddit <- subset(freq, site=="reddit")
length(which(reddit$freq>0&reddit$gender=="f")) # 
round(length(which(reddit$freq>0&reddit$gender=="f"))*100/648  , 2)
# hommes
length(which(reddit$freq>0&reddit$gender=="h")) # 
round(length(which(reddit$freq>0&reddit$gender=="h"))*100/4594  , 2)

round(length(which(reddit$freq>0))*100/5242, 2)
length(which(reddit$freq>0))

# fréquence relative par groupe de genre, sur Reddit
tapply(reddit$freq, reddit$gender, sum) 
round(514*1000000/5329973, 2) # femmes
round(3080*1000000/62552262, 2) 
round(3594*1000000/67882235, 2) 

# test de Wilcoxon
h <- reddit[reddit$gender=="h", ]
f <- reddit[reddit$gender=="f", ]
wilcox.test(f$rel_freq, h$rel_freq, alternative = "greater")

# fréquence par genre, sur twitter
tapply(twitter$freq, twitter$gender, sum) 
tapply(twitter$n_tokens, twitter$gender, sum) 
round(1462*1000000/7300518, 2) # femmes
round(2695*1000000/18897186, 2) # hommes
round(193*1000000/363887 , 2) # nb

# test de kruskall wallis
kruskal.test(twitter$rel_freq~twitter$gender)
# test de Dunn
library(dunn.test)
dunn.test(twitter$rel_freq, twitter$gender, 
          method="bonferroni")


###### Diagramme en mosaïque (section 4.2 de l'article- ######
library(vcd)

# les données
x <- read.csv("doublets_data.csv") # le fichier avec les doublets
z <- subset(x, !ponct=="-.") # on enlève cette combinaison de signes, très peu fréquente

# on crée deux jeux de données séparés pour les deux sites
dat_tw <- subset(z, z$site=="twitter") # il reste 2553 observations
dat_red <- subset(z, z$site=="reddit") # 1488 observations by 651 people. 

# tableaux de contingence
cont_table_tw <- as.data.frame.matrix(table(dat_tw$ponct, dat_tw$gender))
cont_table_red <- as.data.frame.matrix(table(dat_red$ponct, dat_red$gender))

# diagramme en mosaïque pour twitter
tbl_tw <- structable(dat_tw$ponct, dat_tw$gender)
mosaic(tbl_tw, shade = T, direction = "v", varnames = F) 

## diagramme en mosaïque pour reddit
tbl_red <- structable(dat_red$ponct, dat_red$gender)
mosaic(tbl_red, shade = T, direction = "v", varnames = F) 


###### Régression (section 4.3 de l'article) ######
library(lme4)
library(glmulti)

x <- read.csv("doublets_data.csv") # le fichier avec les doublets

# préparation des données
x <- subset(x, x$categorie=="complet_F"|x$categorie=="complet_M") # on ne retient que les doublets complets
x <- subset(x, !x$site=="youtube") # on exclut youtube (pas d'annotation de genre)
dat_reg <- subset(x, !gender=="nb") # on enlève les personnes non binaires (pas suffisamment de données)
dat_reg$dep_var <- ifelse(dat_reg$categorie=="complet_M", 0, 1) # on crée la variable dépendante ; les doublets M/F sont le niveau de référence
dat_reg$gender <- factor(dat_reg$gender, levels=c("h", "f")) # on change le niveau de référence ; les hommes sont le niveau de référence


# on vérifie s'il est pertinent d'intégrer un effet aléatoire
m0.glm = glm(dep_var ~ 1, family = binomial, data = dat_reg) 
m0.glmer = glmer(dep_var ~ (1|id), data = dat_reg, family = binomial) 

aic.glmer <- AIC(logLik(m0.glmer))
aic.glm <- AIC(logLik(m0.glm))
aic.glmer; aic.glm # le modèle avec effet aléatoire a un aic plus faible et explique donc davantage de variance que le modèle sans effet aléatoire

# on crée plusieurs modèles pour les comparer
glmer.glmulti <- function(formula,data, random="",...){
  glmer(paste(deparse(formula),random), 
        family = binomial, 
        data=data, 
        nAGQ = 0,
        control=glmerControl(optimizer="bobyqa"), ...)
}


form_glmulti = as.formula(paste("dep_var ~ gender + site"))
# multi selection for glmer
mfit <- glmulti(form_glmulti,random="+(1 | id)", 
                data = dat_reg,  method = "h", fitfunc = glmer.glmulti,
                crit = "bic", intercept = TRUE, marginality = FALSE, level = 2)

top <- weightable(mfit)
top <- top[1:5,] ; top # effet du site, mais pas du genre. 


m <- glmer(dep_var ~ + site + gender + (1|id), data = dat_reg, family = binomial, nAGQ = 0, control=glmerControl(optimizer="bobyqa"))
summary(m)

# probabilité de production de doublets F/M plutôt que M/F sur Twitter, par rapport à Reddit : 
exp(1.7622)/(1+exp(1.7622))





###### Expressions régulières et listes utilisées pour identifier les doublets ######

# Les méthodes que nous avons utilisées ont été mises au point de façon à générer le moins de bruit et de silence possible. Elles sont très perfectibles, et pourraient servir de point de départ à d'autres études quantitatives du langage inclusif. 

# les packages
library(quanteda)
library(stringr)
library(dplyr)

# Les données : 
# nous avons travaillé avec deux formats des trois corpus :
# 1. des dataframes (créés à partir d'un fichier .csv correspondant à chaque sous-corpus - twitter, reddit et youtube)
# 2. des objets baptisés ci-dessous "toks", créés avec le package quanteda, correspondant à la version tokénisée de chaque sous-corpus. 
# Ces fichiers ne sont pas fournis, pour respecter le RGPD / l'anonymat des internautes
# Nous avons en général combiné les fonctions des packages quanteda et stringr pour obtenir les concordances, en fonction des types de doublets, pour pallier à certaines difficultés rencontrées avec quanteda. 

load("toks.Rdata") # objet quanteda à créer, non fourni
load("x.Rdata") # le corpus sous forme de dataframe, non fourni

### Les doublets abrégés ###
## formes continues ##
# "passé·e", "étudiant.e.s", "prêt-e"

ab1 <- kwic(toks, valuetype = "regex", pattern ="\\b\\w+[^\\d]\\w+(\\w)[-·\\/\\.]\\1?[eés][-·\\/\\.]?[eés]?\\b", window = 16) 
ab1 <- as.data.frame(ab1)
ab1 <- ab1[, c(1, 4:6)]

## doublets abrégés avec E majuscule ##
# exemple : Les professeurEs et chercheurEs québécoisEs 
# cette requête combine stringr et quanteda (qui n'était pas capable d'identifier les doublets avec l'expression régulière mise au point)
y <- str_extract_all(x$body, "\\b[a-z]{3,10}Es?\\b", simplify =T)
y <- as.data.frame(y)
df <- na.omit(y)
df <- df[rowSums(is.na(df) | df == "") != ncol(df), ]
liste <- unlist(df)
liste <- unique(liste)
ab2 <- kwic(toks, pattern=liste, case_insensitive = F, window=16)
ab2 <- as.data.frame(ab2)
ab2 <- ab2[, c(1, 4:6)]

## formes discontinues ##
# "institeur·trices", "chanteur.se.s", etc. 
ab3 <- kwic(toks, valuetype = "regex", pattern ="\\b\\w+eur[.-\\/\\·]\\w?r?ices?\\b" )
ab3 <- as.data.frame(ab3)
ab3 <- ab3[, c(1, 4:6)]

### doublets avec parenthèses ###
ab4 <- kwic(toks, pattern =phrase("( e )"), window = 16) # works !
ab4 <- as.data.frame(ab4)
ab4 <- ab4[, c(1, 4:6)]
ab4 <- distinct(ab4, ab4$pre, ab4$post, .keep_all = T)
ab4 <- ab4[, -5]

### 1.5 UN·E
# [x] validé
ab5 <- kwic(toks, pattern="\\bun[-.\\/·]e\\b", valuetyp="regex", window = 16)
ab5 <- as.data.frame(ab5)
ab5 <- ab5[, c(1, 4:6)]


### barres obliques ###
ab6 <- kwic(toks, pattern=phrase(c("* / e", "* / es", "* / e / s")), window = 16)
ab6 <- as.data.frame(ab6)
ab6 <- ab6[, c(1, 4:6)]

### DOUBLETS COMPLETS ### 
## Doublets M/F ##

# les français et les françaises, les étudiants ou étudiants, etc. 
y <- str_extract(x$body, "\\b(\\w+)s?\\b (et|ou) (les|la)?\\s?\\b\\1es?\\b") # OK
y <- as.data.frame(y)
df <- na.omit(y)
df <- df[rowSums(is.na(df) | df == "") != ncol(df), ]
liste <- unlist(df)
liste <- tolower(liste) ; liste <- unique(liste)


# formes comment "rédacteur ou rédactrice",  "les chanteur et les chanteuses".
y <- str_extract(x$body, "\\b(\\w+)eurs?\\b (et|ou) (les|la)?\\s?\\b\\1\\w+es?\\b")  # OK
y <- as.data.frame(y)
df <- na.omit(y)
df <- df[rowSums(is.na(df) | df == "") != ncol(df), ]
liste2 <- unlist(df)
liste2 <- tolower(liste2) ; liste2 <- unique(liste2)

# la liste pré-établie
liste3 <- c("certain et certaine", "certain ou certaine", "chacun et chacune", "chacun ou chacune", "tous ou toutes", "tous et toutes", "un ou une", "un et une", "le et la", "ton ou ta", "ton et ta", "le ou la", "son ou sa", "il et elle", "il ou elle", "ils et elles", "ils ou elles", "lui et elle", "lui ou elle", "eux et elles", "eux ou elles", "ceux et celles", "ceux ou celles", "celui ou celle", "celui et celle, le / la", "un / une", "ton / ta", "il / elle", "ils / elles", "le ( la )", "un ( une )", "ton ( ta )", "il ( elle )", "ils ( elles )", "le-la", "le.la", "le·la", "un-une", "un.une", "un·une", "ton-ta", "ton.ta", "ton·ta", "il.elle", "il·elle", "il-elle", "ils-elles", "ils.elles", "ils·elles")

all <- c(liste, liste2, liste3)
all <- tolower(all) ; all <- unique(all) 

completM <- kwic(toks, pattern=phrase(all), window=15)

completM <- as.data.frame(completM)
completM <- completM[, c(1, 4:6)]
completMunique <- distinct(completM, completM$pre, completM$post, .keep_all = T)
completM <- completMunique[, -c(5, 6)] # 



## Doublets F/M
# pattern 1
y <- str_extract(x$body, "\\b(\\w+)es?\\b (et|ou) (les|le)?\\s?\\b\\1s?\\b")  # OK
y <- as.data.frame(y)
df <- na.omit(y)
df <- df[rowSums(is.na(df) | df == "") != ncol(df), ]
liste <- unlist(df)
liste <- tolower(liste) ; liste <- unique(liste)

# pattern 2
y <- str_extract(x$body, "\\b(\\w+)(ses?|trices?)\\b (et|ou) (les|le)?\\s?\\b\\1\\w+\\b")  #
y <- as.data.frame(y)
df <- na.omit(y)
df <- df[rowSums(is.na(df) | df == "") != ncol(df), ]
liste2 <- unlist(df)
liste2 <- tolower(liste2) ; liste2 <- unique(liste2)

# autre liste
doubb <-  read.csv("/Users/Marie/Dropbox/University/art_web_inclusif/doublets_complet.csv")
liste3 <- c("certaine et certain", "certaine ou certain", "chacune et chacun", "chacune ou chacun", "toutes ou tous", "toutes et tous", "une ou un", "une et un", "la et le", "ta ou ton", "ta et ton", "la ou le", "sa ou son", "elle et il", "elle ou il", "elles et ils", "elles ou ils", "elle et lui", "elle ou lui", "elles et eux", "elles ou eux", "celles et ceux", "celles ou ceux", "celle ou celui", "celle et celui", "la / le", "une / un", "ta / ton", "elle / il", "elles / ils", "la ( le )", "une ( un )", "ta ( ton )", "elle ( il )", "elles ( ils )", "la-le", "la.le", "la·le", "une-un", "une.un", "une·un", "ta-ton", "ta.ton", "ta·ton", "elle.il", "elle·il", "elle-il", "elles-ils", "elles.ils", "elles·ils")

all <- c(liste, liste2, liste3)
all <- tolower(all) ; all <- unique(all)

completF <- kwic(toks, pattern=phrase(all), window=15)

completF <- as.data.frame(completF)
completF <- completF[, c(1, 4:6)]
completFunique <- distinct(completF, completF$pre, completF$post, .keep_all = T)
completF <- completFunique[, -c(5, 6)] # 
