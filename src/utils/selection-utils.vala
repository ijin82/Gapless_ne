namespace G4 {

    public enum SelectionOp {
        NONE,
        TOGGLE,
        RANGE_REPLACE,
        RANGE_ADD,
    }

    public struct SelectionChange {
        public SelectionOp op;
        public uint start;
        public uint count;
    }

    public SelectionChange compute_modifier_selection (uint position, uint total_items, bool ctrl, bool shift, ref int anchor) {
        var change = SelectionChange () {
            op = SelectionOp.NONE,
            start = 0,
            count = 0,
        };
        if (total_items == 0 || position >= total_items || (!ctrl && !shift))
            return change;

        if (shift && anchor >= 0 && anchor < (int) total_items) {
            var a = (uint) anchor;
            change.start = uint.min (a, position);
            change.count = uint.max (a, position) - change.start + 1;
            change.op = ctrl ? SelectionOp.RANGE_ADD : SelectionOp.RANGE_REPLACE;
        } else {
            change.op = SelectionOp.TOGGLE;
            change.start = position;
            change.count = 1;
            anchor = (int) position;
        }
        return change;
    }
}
