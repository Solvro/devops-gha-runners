unset IMAGE_DEPENDENCIES
unset IMAGE_NEEDS_REBUILD
declare -A IMAGE_DEPENDENCIES
declare -A IMAGE_NEEDS_REBUILD

function get_base_image() {
  local BASE_IMAGE
  # check for cached result
  if [[ -v "IMAGE_DEPENDENCIES[$1]" ]]
  then
    if [[ "${IMAGE_DEPENDENCIES[$1]}" =~ ^N ]]
    then
      # cached "no result"
      return 1
    fi
    echo "${IMAGE_DEPENDENCIES[$1]#Y}"
    return 0
  fi

  if ! BASE_IMAGE="`grep -F 'FROM $IMAGE_NAME' images/$1/Dockerfile`"
  then
    IMAGE_DEPENDENCIES[$1]="N"
    return 1
  fi
  # extract the tag:
  # FROM $IMAGE_NAME:some-image-$RUNNER_VERSION # some comment
  #                 ^----------^^
  BASE_IMAGE="${BASE_IMAGE#*:}"
  BASE_IMAGE="${BASE_IMAGE%-\$*}"
  IMAGE_DEPENDENCIES[$1]="Y$BASE_IMAGE"
  echo "$BASE_IMAGE"
  return 0
}

function fetch_tag_list() {
  local REPO_NAME TOKEN
  if [[ -f "tags.json" ]]
  then
    return
  fi
  REPO_NAME="${IMAGE_NAME#ghcr.io/}"
  curl --fail-with-body -o ghcr-token.json "https://ghcr.io/token?service=ghcr.io&scope=repository:${REPO_NAME}:pull" || ( cat ghcr-token.json && exit 1 )
  TOKEN=`jq -r '.token' ghcr-token.json`
  curl --fail-with-body -o tags.json -H "Authorization: Bearer $TOKEN" "https://ghcr.io/v2/${REPO_NAME}/tags/list" || ( cat tags.json && exit 1 )
}

function should_build() {
  local MODIFIED_COMMIT BASE_IMAGE
  if [[ "$REBUILD_ALL" == "true" ]]
  then
    return 0
  fi

  # check cache
  if [[ -v "IMAGE_NEEDS_REBUILD[$1]" ]]
  then
    if [[ "${IMAGE_NEEDS_REBUILD[$1]}" == "Y" ]]
    then
      return 0
    else
      return 1
    fi
  fi

  # check if it's on the list of images to rebuild
  if [[ ",${REBUILD_IMAGES}," == *",$1,"* ]]
  then
    IMAGE_NEEDS_REBUILD[$1]=Y
    return 0
  fi

  # if dependency image needs rebuild, this one does too
  if BASE_IMAGE="`get_base_image "$1"`" && should_build "`get_base_image "$1"`"
  then
    IMAGE_NEEDS_REBUILD[$1]=Y
    return 0
  fi

  # otherwise check git
  MODIFIED_COMMIT="`git rev-list -1 HEAD -- "images/$1"`"
  if [[ "$MODIFIED_COMMIT" != "$LAST_COMMIT" ]] && git merge-base --is-ancestor "$LAST_COMMIT" "$MODIFIED_COMMIT"
  then
    # yup, modified in this push
    IMAGE_NEEDS_REBUILD[$1]=Y
    return 0
  fi
  # check if the image exists in repo
  fetch_tag_list || exit 1
  if [[ "`jq --arg image "$1-$RUNNER_VERSION" '.tags | any(. == $image)' tags.json`" == "true" ]]
  then
    # yup, can skip
    IMAGE_NEEDS_REBUILD[$1]=N
    return 1
  fi
  # no image, need to build
  IMAGE_NEEDS_REBUILD[$1]=Y
  return 0
}

function queue_image() {
  local TO_ADD BASE_IMAGE IMAGE
  TO_ADD=$1
  if [[ ! -d "images/$TO_ADD" || ! -f "images/$TO_ADD/Dockerfile" ]]
  then
    echo "::error::Missing image: $TO_ADD"
    exit 1
  fi

  # check if we're already in the build queue
  for IMAGE in "${BUILD_ORDER[@]}"
  do
    if [[ "$IMAGE" == "$TO_ADD" ]]
    then
      return
    fi
  done

  # check if we need to rebuild this image
  if ! should_build "$TO_ADD"
  then
    return
  fi

  # check if we depend on another image
  if BASE_IMAGE="`get_base_image "$TO_ADD"`"
  then
    # make sure it is added before us
    queue_image "$BASE_IMAGE"
  fi

  # add ourselves to the queue
  BUILD_ORDER+=("$TO_ADD")
}

function generate_build_order() {
  local IMAGE
  BUILD_ORDER=()
  ## go over each image and try to add it
  ## queue_image will add all dependencies of that image
  ## but it will also skip adding an image that already exists in the queue
  ## it will also skip any images that do not need to be rebuilt
  for IMAGE in images/*
  do
    IMAGE=${IMAGE##*/}
    # make sure the "image" is actually an image
    if [[ ! -d "images/$IMAGE" || ! -f "images/$IMAGE/Dockerfile" ]]
    then
      continue
    fi
    queue_image "$IMAGE"
  done
}
