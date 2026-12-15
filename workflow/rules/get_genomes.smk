rule efetch_accession:
    output:
        "results/{genome}/genbank/{genome}.{format}",
    log:
        "results/{genome}/genbank/{genome}_{format}.log",
    wildcard_constraints:
        format="fasta|gff3",
    conda:
        "../envs/efetch.yml"
    params:
        genbank_id=lambda wc: config["data"][wc.genome]["ncbi"]["genbank"],
    message:
        "download {wildcards.format} from genbank id"
    shell:
        """
        esearch -db nuccore -query {params.genbank_id} 2>{log} | efetch -format {wildcards.format} >{output} 2>>{log}
        """


rule ncbi_datasets:
    output:
        fasta="results/{genome}/ncbi/{genome}.fasta",
        gff="results/{genome}/ncbi/{genome}.gff3",
    log:
        "results/{genome}/ncbi/{genome}.log",
    conda:
        "../envs/ncbi_datasets.yml"
    params:
        accession=lambda wc: config["data"][wc.genome]["ncbi"]["assembly"],
        extra=lambda wc: config["data"][wc.genome]["ncbi"]["extra"] or "",
    message:
        "download genome genome from NCBI"
    shell:
        """
        # Use a local scratch directory
        WORKDIR=$(mktemp -d)
        trap "rm -rf $WORKDIR" EXIT

        ACCESSION="{params.accession}"
        echo "Using accession: $ACCESSION" >{log}

        # Download genome
        datasets download genome accession "$ACCESSION" \
            --include genome,gff3 {params.extra} \
            --filename "$WORKDIR/genome.zip" >>{log} 2>&1

        # Unzip
        unzip -o "$WORKDIR/genome.zip" -d "$WORKDIR/genome" >>{log} 2>&1

        # Collect FASTA
        find "$WORKDIR/genome" -name "*.fna" | sort | xargs cat >{output.fasta}

        # Collect GFF3
        find "$WORKDIR/genome" -name "*.gff" | sort | xargs cat >{output.gff}
        """

rule get_fasta:
    input:
        lambda wc: genome_source(wc, filetype = "fasta")
    output:
        "results/{combined_genome}/fasta/{genome}.fasta",
    log:
        "results/{combined_genome}/fasta/{genome}_fasta.log",
    wildcard_constraints:
        genome="|".join(REFERENCE_GENOMES),
    conda:
        "../envs/basic.yml"
    message:
        "obtaining fasta files"
    shell:
        """
        input_file=$(realpath {input})
        ln -s $input_file {output}
        echo 'made symbolic link from {input} to {output}' >{log}
        """

rule get_gff:
    input:
        lambda wc: genome_source(wc, filetype = "gff"),
    output:
        "results/{combined_genome}/gff/{genome}.gff",
    log:
        "results/{combined_genome}/gff/{genome}_gff.log",
    wildcard_constraints:
        genome="|".join(REFERENCE_GENOMES),
    conda:
        "../envs/basic.yml"
    shell:
        """
        input_file=$(realpath -e {input})
        ln -sf $input_file {output}
        echo 'made symbolic link from {input} to {output}' >{log}
        """