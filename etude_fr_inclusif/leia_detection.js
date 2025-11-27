// Adapted from leai.js at github.com/ANN-MB/LEIA/src/leia.js
const dico = [
["br[èe]f","è?ve","bref$4 brève$4","brève$4","bref$4"],
["s[èe]c","è?c?he","sec$4 sèche$4","sèche$4","sec$4"],
["fra[iî]s?","a?[iî]?che","frais fraîche$4","fraîche$4"],
["prophète","e?sse","prophète$4 prophétesse$4","prophétesse$4","prophète$4"],
["foufou","olle","foufou$4 fofolle$4","fofolle$4","foufou$4"],
["héros?","o?ïne","héros héroïne$4","héroïne$4","héros"],
["aïeux","(?:ïeu)?le","aïeux aïeule$4","aïeule$4","aïeux"],
["vieux","i?eille","vieux vieille$4","vieille$4","vieux"], 
["eur","(?:[oe]r)?esse","$1$2$4 $1$3$4","$1$3$4","$1$2$4"],
["([td])eu?r","[td]?r?ice","$1$2$5 $1$3rice$5","$1$3rice$5","$1$2$5"],
["e(u)?r","(?:eu)?se","$1e$3r$5 $1euse$5","$1euse$5","$1e$3r$5"],
["([ïuri])f","(?:au|eu|er|[iï])?ve","$1$2$5 $1$3ve$5","$1$3ve$5","$1$2$5"],
["([eoa]u)x","(?:[oea]u)?([sdc]{1,2}e)","$1$3x $1$3$5$6","$1$3$5$6","$1$3x"],
["e?aux?","elle|ale","$1$2 $1$3$4","$1$3$4","$1$2"],
["a?in|agnon|ou|ut|a","[ia]g?ne|olle|asse|use","$1$2$4 $1$3$4","$1$3$4","$1$2$4"], 
["[èe]([rnt])","(?:è[rnt])?e","$1e$3$5 $1è$3e$5","$1è$3e$5","$1e$3$5"], 
["le|au|du", "(à |de )?l?aquel[-/.\u00b7\u2219\u2022\u2027\u30fb\uff65\u0387\u22c5\u16eb]le","$2quel $4 laquelle","$4 laquelle","$2quel"],
["du|au","(?:de|à) la","$2 $3","$3","$2"],
["le","l?a","le la","la","le"],
["([mts])on","[mts]a","$3on $3a","$3a","$3a","$3on"],
["ils?","elle","il$4 elle$4","elle$4","il$4"],
["eux|e?lui|ils?","c?elle","$1$2 $1elle$4","$1elle$4","$1$2"],
["franc","que","franc$4 franque$4","franque$4","franc$4"],
["grec","que","grec$4","grecque$4","grec$4"],
["(absou|dissou|tou|tier)s?","(ou)?(te)|(ce)","$3s $3$6$7$8","$3$6$7$8","$3s"],
["clown|blanc|franc(?![-/.\u00b7\u2219\u2022\u2027\u30fb\uff65\u0387\u22c5\u16eb\u2027\u30fb\uff65\u0387\u22c5\u16eb]que)|long|butor|esquimau|andalou|devin|favori|rigolo|filou|loulou|coi|ce","(?:er)?esse|[hudst]e|tte","$2$4 $2$3$4","$2$3$4","$2$4"],
["t","te","$1$2$4 $1$2$3$4","$1$2$3$4","$1$2$4"],
["n","ne","$1$2$4 $1$2$3$4","$1$2$3$4","$1$2$4"],
["pareil|vermeil|bel|nouvel|vieil|fol|mol","le","$2","$2le","$2"],
["il","le","$1$2$4 $1$2$3$4","$1$2$3$4","$1$2$4"], 
["[aeou]l","le","$1$2$4","$1$2$3$4","$1$2$4"], 
["(e)|([^e])","e?sse","$1$3$4$6 $1$4esse","$1$4esse","$1$3$4$6"], 
["s","se","$1s $1$2$3$4","$1$2$3$4","$1s"],
["[ndt]h?","e","$1$2$4 $1$2$3$4","$1$2$3$4","$1$2$4"],
["ü","e","$1u$4","$1üe$4","$1u$4"],
["û","e","$1u$4","$1ue$4","$1u$4"],
["([féilruzhk])|(c)","(f|qu)?[ëe]","$1$3$4$7","$1$3$5$7","$1$3$4$7"], 
["s","e","$1s $1se$4","$1se$4","$1s"],
["","se","$1s $1se$4","$1se$4","$1s"]
];
var mode = 1,
    dm = dico.map((a) => {
      return [new RegExp("([a-z\u00e0-\u00f6\u00f9-\u00ff\u0153]+?)?(" + a[0] + ")[-/.\u00b7\u2219\u2022\u2027\u30fb\uff65\u0387\u22c5\u16eb\u0028](" + a[1] + ")(?:[-/.\u00b7\u2219\u2022\u2027\u30fb\uff65\u0387\u22c5\u16eb\u0029](?!$|\\s))?(s)?(?![a-z\u00e0-\u00f6\u00f9-\u00ff\u0153])", "gi"), a[2], a[3], a[4]];
    });
const r3 = new RegExp("[\u00b7\u2219\u2022\u2027\u30fb\uff65\u0387\u22c5\u16eb][a-z\u00e0-\u00f6\u00f9-\u00ff\u0153]+[\u00b7\u2219\u2022\u2027\u30fb\uff65\u0387\u22c5\u16eb]?([a-z\u00e0-\u00f6\u00f9-\u00ff\u0153]+)?", "gi");
var Chk = (a) => {
  dm.map((b) => {
    var tmp = b[0].exec(a);
    if (tmp) {
      console.log(tmp)
    }
  });
};

function findInclusive(txt) {
  let matches = [];
  let tmp;

  for (const r of dm) {
    while ((tmp = r[0].exec(txt)) !== null) {
      matches.push([tmp[0], tmp.index, tmp[0].length]);
    }
  }
  return matches;
}


function uniqBy(a, key) {
    var seen = {};
    return a.filter(function(item) {
        var k = key(item);
        return seen.hasOwnProperty(k) ? false : (seen[k] = true);
    })
}


function main(documents) {
  let acc = []
  for (var d of documents) {
    acc.push(uniqBy(findInclusive(d), JSON.stringify));
  }
  console.log(JSON.stringify(acc))
}


const chunks = [];

process.stdin.on('data', chunk => chunks.push(Buffer.from(chunk)));
process.stdin.on('end', () => {
  const raw = Buffer.concat(chunks).toString('utf8').trim();
  if (raw.length === 0) {
    console.error('No input received on stdin');
    process.exit(2);
  }
  try {
    const obj = JSON.parse(raw);
    main(obj);
    // obj now contains the parsed JSON. Example: print it back prettified:
    // If you need to use `obj` in code, do it here.
  } catch (err) {
    console.error('Failed to parse JSON from stdin:', err.message);
    process.exit(1);
  }
});

process.stdin.on('error', err => {
  console.error('Stdin error:', err);
  process.exit(1);
});

// Ensure the process reads from stdin
if (process.stdin.isTTY) {
  // No piped input; you can optionally handle interactive input here.
  console.error('No piped input detected. Provide JSON via stdin.');
  process.exit(2);
}
process.stdin.resume();