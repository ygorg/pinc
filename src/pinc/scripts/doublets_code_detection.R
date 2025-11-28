####################  Usages informels du français inclusif : étude des doublets abrégés et complets sur Twitter, Reddit et YouTube ####################  

###### Expressions régulières et listes utilisées pour identifier les doublets ######

# Les méthodes que nous avons utilisées ont été mises au point de façon à générer le moins de bruit et de silence possible. Elles sont très perfectibles, et pourraient servir de point de départ à d'autres études quantitatives du langage inclusif. 

# les packages
library(readr)
library(quanteda)
library(stringr)
library(dplyr)
library(rjson)


input <- file('stdin', 'r')
lines <- readLines(con = input)
close(input)

body <- fromJSON(lines)


# Les données : 
# nous avons travaillé avec deux formats des trois corpus :
# 1. des dataframes (créés à partir d'un fichier .csv correspondant à chaque sous-corpus - twitter, reddit et youtube)
# 2. des objets baptisés ci-dessous "toks", créés avec le package quanteda, correspondant à la version tokénisée de chaque sous-corpus. 
# Ces fichiers ne sont pas fournis, pour respecter le RGPD / l'anonymat des internautes
# Nous avons en général combiné les fonctions des packages quanteda et stringr pour obtenir les concordances, en fonction des types de doublets, pour pallier à certaines difficultés rencontrées avec quanteda. 

# load("toks.Rdata") # objet quanteda à créer, non fourni
# load("x.Rdata") # le corpus sous forme de dataframe, non fourni
a<-"body <- c(
    'les étudiant.e.s du passé·e sont prêt-e.',
    'Les professeurEs et chercheurEs québécoisEs.',
    'les institeur·trices et les chanteur.se.s.',
    'les étudiant(e)s du passé(e) sont prêt(e).',
    'les étudiant ( e ) s du passé ( e ) sont prêt ( e ).',
    'Un/e étudiant et un-e professeur.',
    'les institeur/e/s et les chanteur/es.',
    'les institeur / e / s et les chanteur / es.',
    'les français et les françaises, les étudiants ou étudiantes.',
    'certain et certaine professeurs ainsi que un ou une étudiant.',
    'les françaises et les français, les étudiantes ou étudiants.',
    'certaine et certain professeur ainsi que une ou un étudiant.'
)"

empty_df <- function() {
    # typical kwic column names
    default_cols <- c("docname", "from", "to", "pre", "keyword", "post", "pattern", "proc")
      
    empty <- setNames(data.frame(matrix(ncol = length(default_cols), nrow = 0)),
                      default_cols)
    # set sane types
    empty$from <- integer(0); empty$to <- integer(0)
    empty$docname <- character(0); empty$pre <- character(0)
    empty$keyword <- character(0); empty$post <- character(0)
    empty$pattern <- character(0); empty$proc <- character(0)
    return(empty)
}

kwic_to_df <- function(kwic_res, proc_name) {
  # treat NULL as empty
  if (is.null(kwic_res) || NROW(kwic_res) == 0L) {
    return (empty_df())
  }  
  # non-empty: convert to data.frame
  kwic_res <- as.data.frame(kwic_res, stringsAsFactors = FALSE)
  kwic_res$proc <- proc_name
  return (kwic_res)
}

tokens_spans <- function(toks, texts, tolower = FALSE, return = c("list", "df")) {
  return <- match.arg(return)
  # convert tokens to list of character vectors if needed
  if (inherits(toks, "tokens")) {
    toks_list <- as.list(toks)
  } else if (is.list(toks) && all(vapply(toks, is.character, logical(1)))) {
    toks_list <- toks
  } else {
    stop("toks must be a quanteda 'tokens' object or a list of character vectors.")
  }
  if (missing(texts) || length(texts) == 0) {
    stop("You must provide the original texts as a character vector 'texts'.")
  }
  if (length(texts) != length(toks_list)) {
    stop("Length of 'texts' must equal number of token elements/documents in 'toks'.")
  }
  ndocs <- length(toks_list)
  names(toks_list) <- names(toks_list) %||% names(texts) %||% paste0("doc", seq_len(ndocs))
  # helper: null-coalescing for names
  `%||%` <- function(a, b) if (!is.null(a)) a else b

  out_list <- vector("list", ndocs)
  names(out_list) <- names(toks_list)

  for (i in seq_len(ndocs)) {
    txt <- texts[i]
    toks_i <- toks_list[[i]]
    if (tolower) {
      txt_search <- tolower(txt)
      toks_search <- tolower(toks_i)
    } else {
      txt_search <- txt
      toks_search <- toks_i
    }

    starts <- integer(length(toks_search))
    ends   <- integer(length(toks_search))
    starts[] <- NA_integer_
    ends[]   <- NA_integer_

    search_start <- 1L
    txt_len <- nchar(txt_search, type = "chars")

    for (j in seq_along(toks_search)) {
      token <- toks_search[j]
      if (is.na(token) || token == "") {
        starts[j] <- NA_integer_
        ends[j] <- NA_integer_
        next
      }
      # search the remainder of the text (from search_start to end)
      if (search_start > txt_len) {
        starts[j] <- NA_integer_
        ends[j] <- NA_integer_
        next
      }
      sub_txt <- substring(txt_search, search_start, txt_len)
      # fixed matching is faster and avoids regex pitfalls
      pos_rel <- regexpr(token, sub_txt, fixed = TRUE)[1]
      if (pos_rel == -1L) {
        # not found in remainder -> NA
        starts[j] <- NA_integer_
        ends[j] <- NA_integer_
        # don't update search_start
      } else {
        start_abs <- search_start + pos_rel - 1L
        end_abs <- start_abs + nchar(token, type = "chars") - 1L
        starts[j] <- start_abs
        ends[j] <- end_abs
        # continue search after this token
        search_start <- end_abs + 1L
      }
    } # per-token loop

    df <- data.frame(
      token_index = seq_along(toks_i),
      token = toks_i,
      start = starts,
      end = ends,
      stringsAsFactors = FALSE
    )
    out_list[[i]] <- df
  }

  if (return == "list") return(out_list)

  # combine into one dataframe with docname
  combined <- do.call(rbind, lapply(names(out_list), function(nm) {
    d <- out_list[[nm]]
    d$docname <- nm
    d
  }))
  rownames(combined) <- NULL
  combined[c("docname", "token_index", "token", "start", "end")]
}


toks <- tokens(corpus(body))
x <- as.data.frame(body)
### Les doublets abrégés ###
## formes continues ##
# "passé·e", "étudiant.e.s", "prêt-e"

b <- tokens_spans(toks, body, return='df')
b$token_index <- b$token_index - 1
b$start <- b$start - 1
b$end <- b$end - 1
cat(format_csv(b))
cat('---\n')

ab1 <- kwic(toks, valuetype = "regex", pattern ="\\b\\w+[^\\d]\\w+(\\w)[-·\\/\\.]\\1?[eés][-·\\/\\.]?[eés]?\\b", window = 16) 
ab1 <- kwic_to_df(ab1, "fle1")

## doublets abrégés avec E majuscule ##
# exemple : Les professeurEs et chercheurEs québécoisEs 
# cette requête combine stringr et quanteda (qui n'était pas capable d'identifier les doublets avec l'expression régulière mise au point)
y <- str_extract_all(x$body, "\\b[a-z]{3,10}Es?\\b", simplify =T)
y <- as.data.frame(y)
df <- na.omit(y)
df <- df[rowSums(is.na(df) | df == "") != ncol(df), ]
liste <- unlist(df)
liste <- unique(liste)
if (is.null(liste)) {
    ab2 <- empty_df()
} else {
    ab2 <- kwic(toks, pattern=liste, case_insensitive = F, window=16)
    ab2 <- kwic_to_df(ab2, "fle2")
}

## formes discontinues ##
# "institeur·trices", "chanteur.se.s", etc. 
ab3 <- kwic(toks, valuetype = "regex", pattern ="\\b\\w+eur[.-\\/\\·]\\w?r?ices?\\b" )
ab3 <- kwic_to_df(ab3, "fle3")

### doublets avec parenthèses ###
ab4 <- kwic(toks, pattern =phrase("( e )"), window = 16) # works !
ab4 <- kwic_to_df(ab4, "fle4")
ab4 <- distinct(ab4, ab4$pre, ab4$post, .keep_all = T)
ab4 <- ab4[, -c(9,10)]

### 1.5 UN·E
# [x] validé
ab5 <- kwic(toks, pattern="\\bun[-.\\/·]e\\b", valuetyp="regex", window = 16)
ab5 <- kwic_to_df(ab5, "fle5")


### barres obliques ###
ab6 <- kwic(toks, pattern=phrase(c("* / e", "* / es", "* / e / s")), window = 16)
ab6 <- kwic_to_df(ab6, "fle6")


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
completM <- kwic_to_df(completM, "completM")
completMunique <- distinct(completM, completM$pre, completM$post, .keep_all = T)
#completM <- completMunique[, 1:length(completFunique)-2]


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
# doubb <-  read.csv("/Users/Marie/Dropbox/University/art_web_inclusif/doublets_complet.csv")
liste3 <- c("certaine et certain", "certaine ou certain", "chacune et chacun", "chacune ou chacun", "toutes ou tous", "toutes et tous", "une ou un", "une et un", "la et le", "ta ou ton", "ta et ton", "la ou le", "sa ou son", "elle et il", "elle ou il", "elles et ils", "elles ou ils", "elle et lui", "elle ou lui", "elles et eux", "elles ou eux", "celles et ceux", "celles ou ceux", "celle ou celui", "celle et celui", "la / le", "une / un", "ta / ton", "elle / il", "elles / ils", "la ( le )", "une ( un )", "ta ( ton )", "elle ( il )", "elles ( ils )", "la-le", "la.le", "la·le", "une-un", "une.un", "une·un", "ta-ton", "ta.ton", "ta·ton", "elle.il", "elle·il", "elle-il", "elles-ils", "elles.ils", "elles·ils")

all <- c(liste, liste2, liste3)
all <- tolower(all) ; all <- unique(all)

completF <- kwic(toks, pattern=phrase(all), window=15)

completF <- kwic_to_df(completF, "completF")
completFunique <- distinct(completF, completF$pre, completF$post, .keep_all = T)
#completF <- completFunique[, 1:length(completFunique)-2]

# Example of print
#capture.output(names(ab4), file=stderr())


all_annot <- rbind(ab1, ab2, ab3, ab4, ab5, ab6, completM, completF)
if (NROW(all_annot) > 0L) {
    all_annot$from <- all_annot$from - 1
    all_annot$to <- all_annot$to - 1
}
cat(format_csv(all_annot))