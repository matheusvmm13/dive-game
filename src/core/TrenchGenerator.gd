class_name TrenchGenerator
extends RefCounted

## The call site free levels use: a thin facade over the seeded chunk assembler (see
## ChunkAssembler for the four-zone stitch and the depth ramp). Tutorials and lessons
## never call it; their trenches are scripted (TutorialCampaign).

const LENGTH := ChunkAssembler.LENGTH
## Depth where the shallows end and where the deep ends; the UI colours by these.
const SHALLOW_END := ChunkAssembler.ZONE_A_END
const MID_END := ChunkAssembler.ZONE_C_END


static func generate(seed_value: int, length: int = LENGTH, stratum_number: int = 0) -> TrenchGraph:
	return ChunkAssembler.assemble(seed_value, length, stratum_number)
