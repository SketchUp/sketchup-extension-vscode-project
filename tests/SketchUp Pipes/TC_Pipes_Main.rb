require 'testup/testcase'

require 'sketchup_pipes/spec'
require 'sketchup_pipes/geometry'
require 'sketchup_pipes/snap_index'

module SketchupPipes
  module Tests
    class TC_Pipes_Main < TestUp::TestCase
      def setup
        start_with_empty_model
      end

      def test_pipe_records_two_opposed_connector_ports
        spec = PipeSpec.new('Steel', 'Custom 50', 'User-defined / unverified', 50.mm, 3.mm)
        start_point = Geom::Point3d.new(10, 20, 30)
        end_point = Geom::Point3d.new(10, 20, 130)

        group = Geometry.create_pipe(Sketchup.active_model, start_point, end_point, spec)
        connectors = JSON.parse(group.get_attribute(Geometry::DICTIONARY, Geometry::CONNECTORS_KEY))

        assert_equal(2, connectors.length)
        assert_equal(start_point, group.transformation * Geom::Point3d.new(connectors[0]['position']))
        assert_equal(end_point, group.transformation * Geom::Point3d.new(connectors[1]['position']))
        first_axis = group.transformation * Geom::Vector3d.new(connectors[0]['axis'])
        second_axis = group.transformation * Geom::Vector3d.new(connectors[1]['axis'])
        assert_in_delta(-1.0, first_axis.dot(second_axis), 0.0001)
      end

      def test_elbow_has_two_perpendicular_connector_axes
        spec = PipeSpec.new('PVC', 'Custom 40', 'User-defined / unverified', 40.mm, 2.mm)
        bend_radius = 100.mm

        group = Geometry.create_elbow(Sketchup.active_model, ORIGIN, spec, bend_radius)
        connectors = JSON.parse(group.get_attribute(Geometry::DICTIONARY, Geometry::CONNECTORS_KEY))
        first_axis = Geom::Vector3d.new(connectors[0]['axis'])
        second_axis = Geom::Vector3d.new(connectors[1]['axis'])

        assert_equal(2, connectors.length)
        assert_in_delta(0.0, first_axis.dot(second_axis), 0.0001)
        assert_in_delta(bend_radius.to_f, connectors[1]['position'][0], 0.0001)
        assert_in_delta(bend_radius.to_f, connectors[1]['position'][2], 0.0001)
      end

      def test_snap_compatibility_requires_matching_material_and_dimensions
        steel_pipe = PipeSpec.new('Steel', 'A', 'User-defined / unverified', 50.mm, 3.mm)
        same_pipe = PipeSpec.new('steel', 'B', 'Other reference', 50.mm, 3.mm)
        pvc_pipe = PipeSpec.new('PVC', 'A', 'User-defined / unverified', 50.mm, 3.mm)
        different_diameter = PipeSpec.new('Steel', 'A', 'User-defined / unverified', 60.mm, 3.mm)

        assert(steel_pipe.snap_compatible?(same_pipe))
        refute(steel_pipe.snap_compatible?(pvc_pipe))
        refute(steel_pipe.snap_compatible?(different_diameter))
      end

      def test_pipe_endpoint_snaps_to_matching_elbow_port_with_opposed_axes
        spec = PipeSpec.new('Steel', 'Custom 50', 'User-defined / unverified', 50.mm, 3.mm)
        elbow = Geometry.create_elbow(Sketchup.active_model, ORIGIN, spec, 100.mm)
        pipe = Geometry.create_pipe(Sketchup.active_model,
                                    Geom::Point3d.new(0, 0, -100),
                                    ORIGIN,
                                    spec)

        snap = SnapIndex.nearest(Sketchup.active_model, ORIGIN, spec, Z_AXIS)

        assert_equal(elbow, snap[:group])
        assert_equal(ORIGIN, snap[:point])
        assert_in_delta(-1.0, snap[:axis].dot(Z_AXIS), 0.0001)
        assert(pipe.valid?)
      end

      def test_pipe_start_connector_snaps_outward_from_elbow
        spec = PipeSpec.new('PVC', 'Custom 40', 'User-defined / unverified', 40.mm, 2.mm)
        elbow = Geometry.create_elbow(Sketchup.active_model, ORIGIN, spec, 100.mm)
        elbow_end = Geom::Point3d.new(100.mm, 0, 100.mm)
        pipe = Geometry.create_pipe(Sketchup.active_model,
                                    elbow_end,
                                    elbow_end.offset(X_AXIS, 100.mm),
                                    spec)

        elbow_port = SnapIndex.nearest(
          Sketchup.active_model,
          elbow_end,
          spec,
          Geom::Vector3d.new(-1, 0, 0)
        )
        pipe_connectors = JSON.parse(pipe.get_attribute(Geometry::DICTIONARY, Geometry::CONNECTORS_KEY))
        pipe_start_axis = pipe.transformation * Geom::Vector3d.new(pipe_connectors[0]['axis'])

        assert_equal(elbow, elbow_port[:group])
        assert_equal(elbow_end, elbow_port[:point])
        assert_in_delta(-1.0, elbow_port[:axis].dot(pipe_start_axis), 0.0001)
      end
    end
  end
end
