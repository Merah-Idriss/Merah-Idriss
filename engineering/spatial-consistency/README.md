# Spatially consistent channel modeling

An illustrative sum-of-sinusoids example for a mobile user, motivated by research on channel spatial consistency. A fixed collection of angles and phases is retained along the trajectory; independently redrawn fading forms the control. Compare the estimated correlation with the isotropic reference (J_0(2pi d/lambda)).

```matlab
cd engineering/spatial-consistency
out = mobile_channel(true);
```

This standalone example is not a full implementation of 3GPP TR 38.901, and does not include internal internship source code, measurements or reports.
