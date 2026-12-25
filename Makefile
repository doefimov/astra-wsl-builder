DIST_DIR := dist
ASTRA17 ?= 1.7.11
ASTRA18 ?= 1.8.7
BASE17 ?= registry.astralinux.ru/library/astra/ubi17:$(ASTRA17)
BASE18 ?= registry.astralinux.ru/library/astra/ubi18:$(ASTRA18)

ifeq ($(OS),Windows_NT)
    RM    = powershell -Command "Remove-Item -Recurse -Force -ErrorAction SilentlyContinue"
    MKDIR = powershell -Command "New-Item -ItemType Directory -Force -Path"
else
    RM    = rm -rf
    MKDIR = mkdir -p
endif

.PHONY: all latest build18 build17 clean

all: build18 build17

latest:
	bash .github/versions.sh --build "$(MAKE)"

build17 build18: build%:
	$(MKDIR) $(DIST_DIR)
	docker buildx build --platform linux/amd64 \
	    --build-arg BASE_IMAGE=$(BASE$*) \
	    --build-arg VERSION=$* \
	    --output type=tar,dest=$(DIST_DIR)/AstraSE$*-$(ASTRA$*).wsl .

clean:
	$(RM) $(DIST_DIR)
