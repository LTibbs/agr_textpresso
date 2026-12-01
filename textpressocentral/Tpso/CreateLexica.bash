#!/bin/bash
# 
# File:   CreateLexica.bash
# Author: mueller
#
# Created on Sep 27, 2019, 12:17:27 AM
#
echo "drop table ontologymembers" | psql www-data
tpso -j /usr/local/etc/tpsoinput.json
echo "grant all privileges on table ontologymembers to \"www-data\"" | psql www-data
LIST=`echo "select tablename from pg_tables" | psql www-data | grep tpontology`
jmax=$(nproc)
jct=0
# Case and Zm-prefix spellings for the maize gene tables, built by
# maizegdb_textpresso_implementation/bin/build_gene_variants.py.
GENE_VARIANTS=${TEXTPRESSO_GENE_VARIANTS:-/data/textpresso/annotation_build/gene_variants.tsv}
for i in $LIST
do
    # Maize gene ontology synonyms include generic-word fragments (e.g.
    # "MARK", a real gene symbol) that shouldn't be inflected into forms
    # like "marked"/"marking" and matched as false positives in full text.
    # 2026-11-03: instead of inflections they get only the case and Zm
    # spellings in $GENE_VARIANTS (ABP1/Abp1/ZmABP1 for abp1), because the
    # lexicon trie is case-sensitive. No file: no variants, as before.
    case "$i" in
        tpontology_zmays_genes*)
            if [[ -s "$GENE_VARIANTS" ]]
            then
                psql -q -v ON_ERROR_STOP=1 www-data <<EOF
create temp table gene_variants (term text, variants text);
\copy gene_variants from '$GENE_VARIANTS'
update $i t set lexicalvariations = v.variants from gene_variants v where t.term = v.term;
EOF
            fi
            continue
            ;;
    esac
    generatelexicalvariations $i &
    jct=$((jct+1))
    if [[ $(($jct % $jmax)) == 0 ]]
    then
	wait
    fi
done
wait
