"""Tutorial step before vai_c_caffe: deploy.prototxt must start with exactly one plain
Input layer (1x3x224x224) - drop transform_param / phase / extra data layers the quantizer emits."""
import re, sys
p = sys.argv[1]
s = open(p).read()
blocks = re.findall(r"layer\s*\{.*?\n\}\n?", s, re.S)
head = s[:s.index(blocks[0])] if blocks else s
keep = [b for b in blocks if not re.search(r'name:\s*"data"', b)]
data = """layer {
  name: "data"
  type: "Input"
  top: "data"
  input_param {
    shape {
      dim: 1
      dim: 3
      dim: 224
      dim: 224
    }
  }
}
"""
open(p, "w").write(head + data + "".join(keep))
print("fixed", p, "-", len(blocks) - len(keep), "data layer(s) replaced")
