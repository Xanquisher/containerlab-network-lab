# Run on Linux, macOS (Docker Desktop) or WSL2 with Docker. Keep the repo on the Linux filesystem on WSL2 for best results.
.PHONY: gen deploy configure verify failure-test drills-test destroy up

gen:            ## regenerate configs/*.cli from the data model in scripts/gen_configs.py
	python3 scripts/gen_configs.py

deploy:         ## start the 6 lab nodes (first run pulls ~3.5 GB of images)
	bash scripts/clab.sh deploy -t topology/dc-fabric.clab.yml

configure:      ## push the generated configs to the four routers
	bash scripts/configure.sh

verify:         ## 12 checks: BGP, ECMP, reachability, path
	bash scripts/verify.sh

failure-test:   ## fail a spine link under traffic and measure the loss
	bash scripts/failure-test.sh

drills-test:    ## maintainer self-test of the 5 fault drills
	bash scripts/selftest-drills.sh

destroy:        ## remove the lab and free its memory
	bash scripts/clab.sh destroy -t topology/dc-fabric.clab.yml --cleanup

up: deploy      ## deploy, configure, wait for BGP, verify
	sleep 15 && $(MAKE) configure && sleep 75 && $(MAKE) verify
