classdef JavaMethod
	% This is a trick needed to call a Java method which accepts a primitive
	% array, which is assumed to be passed by reference (something MATLAB
	% cannot do). The trick is taken from the JavaMethodWrapper MATLAB Central
	% submission (https://it.mathworks.com/matlabcentral/fileexchange/74308-javamethodwrapper),
	% which offers a general solution to the problem. This is a greatly
	% simplified implementation tailored to our use case.

	properties (GetAccess = public, SetAccess = immutable)
		className(1,1)		string
		methodName(1,1)		string
	end

	properties (GetAccess = private, SetAccess = immutable)
		method
	end

	methods
		function this = JavaMethod (className, methodName, arg)
			% This is a trick needed to call a Java method which accepts a primitive
			% array, which is assumed to be passed by reference (something MATLAB
			% cannot do). The trick is taken from the JavaMethodWrapper MATLAB Central
			% submission (https://it.mathworks.com/matlabcentral/fileexchange/74308-javamethodwrapper),
			% which offers a general solution to the problem. This is a greatly
			% simplified implementation tailored to our use case.

			arguments
				className(1,1)		string
				methodName(1,1)		string
			end

			arguments (Repeating)
				arg
			end

			classObj = java.lang.Class.forName(className);
			types = javaArray('java.lang.Class', 3);
			for i=1:length(arg)
				if ischar(arg{i}) || isstring(arg{i})
					arg{i} = string(arg{i});
					if ~isscalar(arg{i})
						error('Arguments must be scalar strings or Java classes.');
					end
					types(i) = java.lang.Class.forName(arg{i});
				else
					if ~isa(arg{i}, 'java.lang.Class')
						error('Arguments must be scalar strings or Java classes.');
					end
					types(i) = arg{i};
				end
			end

			this.className = className;
			this.methodName = methodName;
			this.method = classObj.getMethod(methodName, types);
		end

		function [varargout] = call (this, javaObj, varargin)
			list = java.util.Arrays.asList(varargin);
			joa = list.toArray();
			varargout{1} = invoke(this.method, javaObj, joa);
			varargout(2:length(varargin)+1) = cell(joa);
		end
	end
end