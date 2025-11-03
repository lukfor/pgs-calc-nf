# pgs-calc-nf
[![nf-test](https://img.shields.io/badge/tested_with-nf--test-337ab7.svg)](https://github.com/askimed/nf-test)

> Nextflow pipeline to calculate polygenic scores using pgs-calc

## Requirements

- Nextflow
- Python 3
- pgs-calc >= 1.6.2

## Execution

Run the pipeline using the local installation of pgs-calc:

```
export PATH=$PATH:/Users/lukfor/Development/git/pgs-calc/target/pgs-calc-1.6.2/

nextflow run main.nf \
  --genotypes "data/genotypes.*.vcf.gz" \
  --score "data/PGS000004.txt.gz" \
  --output "output"
```


## Contact

Lukas Forer (@lukfor), Institute of Genetic Epidemiology, Medical University of Innsbruck

## License

pgs-calc-nf is MIT Licensed.
