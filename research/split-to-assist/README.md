# Split to Assist | Inter-cell transmission points

![File assistance concept](../../media/split.png)

A file can be divided between a serving station and an assisting transmission point. A faster individual link does not necessarily mean a faster file: completion requires all assigned parts to finish.

For two positive fractions (omega_1+omega_2=1), if both subfiles are served concurrently, parent completion is the maximum of the subfile completion times. This naturally connects resource allocation with flow-level performance.

## Public example

```matlab
cd research/split-to-assist
out = split_demo(true);
```

The illustrative two-queue experiment uses fictional capacities and traffic. It compares file-rate bounds as the allocation fraction varies, using a fixed-capacity processor-sharing model. The conditional-activity helper distinguishes busy conditioning from a tagged-user service event; surrogate Markov expressions are not universal bounds for shared-parent queues.

This is a selected demonstration, not the complete submitted simulator. No submitted-paper results are reproduced. The research status is submitted, not accepted.
